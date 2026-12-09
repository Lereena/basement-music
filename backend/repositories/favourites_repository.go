package repositories

import (
	"encoding/json"
	"net/http"

	"github.com/Lereena/server_basement_music/middleware"
	"github.com/Lereena/server_basement_music/models"
	"github.com/Lereena/server_basement_music/respond"
	"github.com/gorilla/mux"
	"gorm.io/gorm"
)

type FavouritesRepository struct {
	DB *gorm.DB
}

// GET /api/user/favourites
func (repo *FavouritesRepository) GetFavourites(w http.ResponseWriter, r *http.Request) {
	user, _ := middleware.UserFromContext(r.Context())

	var favs []models.Favourite
	repo.DB.Where("user_id = ?", user.ID).Order("created_at DESC").Find(&favs)

	trackIDs := make([]string, len(favs))
	for i, f := range favs {
		trackIDs[i] = f.TrackID
	}

	var tracks []models.Track
	if len(trackIDs) > 0 {
		repo.DB.Where("id IN ?", trackIDs).Find(&tracks)

		trackMap := make(map[string]models.Track, len(tracks))
		for _, t := range tracks {
			trackMap[t.Id] = t
		}
		tracks = make([]models.Track, 0, len(trackIDs))
		for _, id := range trackIDs {
			if t, ok := trackMap[id]; ok {
				tracks = append(tracks, t)
			}
		}
	} else {
		tracks = []models.Track{}
	}

	json.NewEncoder(w).Encode(tracks)
}

// POST /api/user/favourites/{trackId}
func (repo *FavouritesRepository) AddFavourite(w http.ResponseWriter, r *http.Request) {
	user, _ := middleware.UserFromContext(r.Context())
	trackID := mux.Vars(r)["trackId"]

	fav := models.Favourite{UserID: user.ID, TrackID: trackID}
	repo.DB.Where(fav).FirstOrCreate(&fav)

	w.WriteHeader(http.StatusCreated)
}

// DELETE /api/user/favourites/{trackId}
func (repo *FavouritesRepository) RemoveFavourite(w http.ResponseWriter, r *http.Request) {
	user, _ := middleware.UserFromContext(r.Context())
	trackID := mux.Vars(r)["trackId"]

	repo.DB.Where("user_id = ? AND track_id = ?", user.ID, trackID).Delete(&models.Favourite{})
	respond.RespondError(w, http.StatusNoContent, "")
}

// GET /api/user/favourites/playlists
func (repo *FavouritesRepository) GetFavouritePlaylists(w http.ResponseWriter, r *http.Request) {
	user, _ := middleware.UserFromContext(r.Context())

	var favs []models.FavouritePlaylist
	repo.DB.Where("user_id = ?", user.ID).Order("created_at DESC").Find(&favs)

	playlists := make([]models.Playlist, 0, len(favs))
	if len(favs) > 0 {
		playlistIDs := make([]string, len(favs))
		for i, f := range favs {
			playlistIDs[i] = f.PlaylistID
		}

		var found []models.Playlist
		repo.DB.Model(&models.Playlist{}).Where("id IN ?", playlistIDs).Find(&found)

		playlistMap := make(map[string]models.Playlist, len(found))
		for _, p := range found {
			playlistMap[p.Id] = p
		}
		for _, id := range playlistIDs {
			if p, ok := playlistMap[id]; ok {
				p.Tracks = loadOrderedPlaylistTracks(repo.DB, p.Id)
				playlists = append(playlists, p)
			}
		}
	}

	json.NewEncoder(w).Encode(playlists)
}

// POST /api/user/favourites/playlists/{playlistId}
func (repo *FavouritesRepository) AddFavouritePlaylist(w http.ResponseWriter, r *http.Request) {
	user, _ := middleware.UserFromContext(r.Context())
	playlistID := mux.Vars(r)["playlistId"]

	var count int64
	repo.DB.Model(&models.Playlist{}).Where("id = ?", playlistID).Count(&count)
	if count == 0 {
		respond.RespondError(w, http.StatusNotFound, "Playlist not found")
		return
	}

	fav := models.FavouritePlaylist{UserID: user.ID, PlaylistID: playlistID}
	repo.DB.Where(fav).FirstOrCreate(&fav)

	w.WriteHeader(http.StatusCreated)
}

// DELETE /api/user/favourites/playlists/{playlistId}
func (repo *FavouritesRepository) RemoveFavouritePlaylist(w http.ResponseWriter, r *http.Request) {
	user, _ := middleware.UserFromContext(r.Context())
	playlistID := mux.Vars(r)["playlistId"]

	repo.DB.Where("user_id = ? AND playlist_id = ?", user.ID, playlistID).Delete(&models.FavouritePlaylist{})
	w.WriteHeader(http.StatusNoContent)
}
