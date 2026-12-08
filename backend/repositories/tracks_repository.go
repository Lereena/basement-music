package repositories

import (
	"encoding/json"
	"fmt"
	"log"
	"mime"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"strings"

	"github.com/Lereena/server_basement_music/config"
	"github.com/Lereena/server_basement_music/models"
	"github.com/Lereena/server_basement_music/respond"
	"github.com/agnivade/levenshtein"
	"github.com/google/uuid"
	"github.com/gorilla/mux"
	"gorm.io/gorm"
)

// Audio types missing from Go's built-in table (and from the slim container
// image). Without them, e.g. .m4a is served as application/octet-stream and
// iOS AVPlayer refuses to play it.
func init() {
	for ext, typ := range map[string]string{
		".m4a":  "audio/mp4",
		".aac":  "audio/aac",
		".flac": "audio/flac",
		".ogg":  "audio/ogg",
		".opus": "audio/ogg",
		".wav":  "audio/wav",
		".mp3":  "audio/mpeg",
	} {
		_ = mime.AddExtensionType(ext, typ)
	}
}

type TracksRepository struct {
	DB  *gorm.DB
	Cfg *config.Config
}

func (repo *TracksRepository) Init() {
	repo.DB.AutoMigrate(&models.Track{})
}

func (repo *TracksRepository) GetTracks(w http.ResponseWriter, r *http.Request) {
	var tracks []models.Track
	repo.DB.Model(&models.Track{}).Order("created_at DESC").Find(&tracks)
	json.NewEncoder(w).Encode(&tracks)
}

func (repo *TracksRepository) SearchTracks(w http.ResponseWriter, r *http.Request) {
	query := r.URL.Query().Get("query")

	urlDecodedQuery, err := url.QueryUnescape(query)
	if err != nil {
		respond.RespondError(w, http.StatusBadRequest, "Failed to decode search query")
		return
	}

	searchQuery := "%" + strings.ToLower(urlDecodedQuery) + "%"

	var tracks []models.Track
	repo.DB.Where("title ILIKE ?", searchQuery).Or("artist ILIKE ?", searchQuery).Table("tracks").Find(&tracks)

	if urlDecodedQuery != "" {
		sort.Slice(tracks, func(i, j int) bool {
			return similarity(tracks[i].Title, searchQuery) > similarity(tracks[j].Title, searchQuery) || similarity(tracks[i].Artist, searchQuery) > similarity(tracks[j].Artist, searchQuery)
		})
	}

	json.NewEncoder(w).Encode(&tracks)
}

func similarity(s1, s2 string) int {
	return levenshtein.ComputeDistance(s1, s2)
}

func (repo *TracksRepository) GetTrack(w http.ResponseWriter, r *http.Request) {
	params := mux.Vars(r)

	var track models.Track
	repo.DB.Where(&models.Track{Id: params["id"]}).First(&track)
	fmt.Printf("%v", track)

	http.ServeFile(w, r, filepath.Join(repo.Cfg.MusicPath, track.Url))
}

func (repo *TracksRepository) CreateTrack(artist string, title string, duration int, url string, cover string) string {
	track := models.Track{
		Id: uuid.New().String(), Artist: artist, Title: title, Duration: duration, Url: url, Cover: cover,
	}
	repo.DB.Create(&track)

	return track.Id
}

func (repo *TracksRepository) EditTrack(w http.ResponseWriter, r *http.Request) {
	params := mux.Vars(r)
	id := params["id"]

	if id == "" {
		respond.RespondError(w, http.StatusBadRequest, "Track id is empty")
		return
	}

	newTitle := strings.TrimSpace(r.FormValue("title"))
	newArtist := strings.TrimSpace(r.FormValue("artist"))
	newCover := strings.TrimSpace(r.FormValue("cover"))

	var track models.Track
	repo.DB.Where(&models.Track{Id: id}).First(&track)

	newTrack := models.Track{}
	if newTitle != "" {
		newTrack.Title = newTitle
	}
	if newArtist != "" {
		newTrack.Artist = newArtist
	}
	if newCover != "" {
		newTrack.Cover = newCover
	}

	repo.DB.Model(&track).Updates(newTrack)

	respond.RespondJSON(w, http.StatusOK, track)
}

// DeleteTrack permanently removes a track everywhere: playlists, every user's
// favourites and listening history, artist links, the tracks list, and the
// audio file itself — the file must go too, or the next directory scan would
// recreate the track. Artists left with nothing are pruned like on rebind.
// DELETE /api/admin/track/{id}
func (repo *TracksRepository) DeleteTrack(w http.ResponseWriter, r *http.Request) {
	id := mux.Vars(r)["id"]

	var track models.Track
	if err := repo.DB.Where(&models.Track{Id: id}).First(&track).Error; err != nil {
		respond.RespondError(w, http.StatusNotFound, "Track not found")
		return
	}

	err := repo.DB.Transaction(func(tx *gorm.DB) error {
		steps := []func() error{
			func() error { return tx.Where("track_id = ?", id).Delete(&models.PlaylistTrack{}).Error },
			func() error { return tx.Unscoped().Where("track_id = ?", id).Delete(&models.Favourite{}).Error },
			func() error { return tx.Unscoped().Where("track_id = ?", id).Delete(&models.ListenEvent{}).Error },
			func() error { return tx.Exec("DELETE FROM artist_tracks WHERE track_id = ?", id).Error },
			func() error { return tx.Exec("DELETE FROM tracks WHERE id = ?", id).Error },
		}
		for _, step := range steps {
			if err := step(); err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		log.Printf("DeleteTrack DB error for %s: %v", id, err)
		respond.RespondError(w, http.StatusInternalServerError, "Failed to delete track")
		return
	}

	repo.removeTrackFiles(track.Url)
	PruneOrphanArtists(repo.DB)

	w.WriteHeader(http.StatusNoContent)
}

// removeTrackFiles deletes the track's audio file along with any dash-variant
// duplicates of it, since the scan treats those as the same song and would
// otherwise resurrect the track from the remaining copy. Files still pointed to
// by another track record are kept. Must run after the deleted track's own
// record is gone, so it doesn't count itself as a user of the file.
func (repo *TracksRepository) removeTrackFiles(trackUrl string) {
	if trackUrl == "" {
		return
	}
	entries, err := os.ReadDir(repo.Cfg.MusicPath)
	if err != nil {
		log.Printf("DeleteTrack: failed to read music directory: %v", err)
		return
	}

	canonUrl := CanonicalizeDashes(trackUrl)
	var candidates []string
	for _, entry := range entries {
		if !entry.IsDir() && CanonicalizeDashes(entry.Name()) == canonUrl {
			candidates = append(candidates, entry.Name())
		}
	}
	if len(candidates) == 0 {
		return
	}

	var inUse []string
	if err := repo.DB.Model(&models.Track{}).Where("url IN ?", candidates).Pluck("url", &inUse).Error; err != nil {
		// Can't tell which files are still referenced — keep them all rather
		// than risk breaking another track.
		log.Printf("DeleteTrack: failed to check file references, keeping files: %v", err)
		return
	}
	keep := make(map[string]bool, len(inUse))
	for _, url := range inUse {
		keep[url] = true
	}

	for _, name := range candidates {
		if keep[name] {
			log.Printf("DeleteTrack: keeping file %s, another track still uses it", name)
			continue
		}
		if err := os.Remove(filepath.Join(repo.Cfg.MusicPath, name)); err != nil {
			log.Printf("DeleteTrack: failed to remove file %s: %v", name, err)
		}
	}
}
