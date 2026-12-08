package repositories

import (
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"regexp"
	"strconv"
	"strings"
	"time"

	"github.com/Lereena/server_basement_music/middleware"
	"github.com/Lereena/server_basement_music/models"
	"github.com/Lereena/server_basement_music/respond"
	"golang.org/x/text/unicode/norm"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"
)

var artistSeparators = regexp.MustCompile(`(?i)\s*(?:,|&|\bfeat\.?\s|\bft\.?\s)\s*`)

// artistKey identifies an artist across duplicate rows and display strings.
func artistKey(name string) string {
	return "artist:" + strings.ToLower(norm.NFC.String(strings.TrimSpace(name)))
}

func splitArtistNames(display string) []string {
	var names []string
	for _, part := range artistSeparators.Split(display, -1) {
		if part = strings.TrimSpace(part); part != "" {
			names = append(names, part)
		}
	}
	return names
}

// WrappedRepository prepares yearly "Wrapped" reports from listen events and
// controls when users can see them.
//
// Admin flow: generate (compute reports for everyone) → publish with an
// end date (users get the banner) → optionally unpublish. Users fetch their
// report while the campaign is live and mark it seen once opened from the
// banner.
type WrappedRepository struct {
	DB *gorm.DB
	// Now is overridable in tests.
	Now func() time.Time
}

func (repo *WrappedRepository) Init() {
	repo.DB.AutoMigrate(&models.WrappedCampaign{}, &models.WrappedReport{})
}

func (repo *WrappedRepository) now() time.Time {
	if repo.Now != nil {
		return repo.Now()
	}
	return time.Now()
}

type wrappedCampaignResponse struct {
	Year           int        `json:"year"`
	GeneratedAt    *time.Time `json:"generated_at"`
	ReportsCount   int        `json:"reports_count"`
	PublishedAt    *time.Time `json:"published_at"`
	AvailableUntil *time.Time `json:"available_until"`
	Live           bool       `json:"live"`
}

type userWrappedResponse struct {
	Available      bool            `json:"available"`
	Year           int             `json:"year,omitempty"`
	AvailableUntil *time.Time      `json:"available_until,omitempty"`
	Seen           bool            `json:"seen"`
	Report         json.RawMessage `json:"report,omitempty"`
}

func (repo *WrappedRepository) campaignResponse(c models.WrappedCampaign) wrappedCampaignResponse {
	return wrappedCampaignResponse{
		Year:           c.Year,
		GeneratedAt:    c.GeneratedAt,
		ReportsCount:   c.ReportsCount,
		PublishedAt:    c.PublishedAt,
		AvailableUntil: c.AvailableUntil,
		Live:           repo.isLive(c),
	}
}

func (repo *WrappedRepository) isLive(c models.WrappedCampaign) bool {
	return c.PublishedAt != nil && c.AvailableUntil != nil && repo.now().Before(*c.AvailableUntil)
}

func yearParam(r *http.Request, fallback int) (int, bool) {
	raw := r.URL.Query().Get("year")
	if raw == "" {
		raw = r.FormValue("year")
	}
	if raw == "" {
		return fallback, true
	}
	year, err := strconv.Atoi(raw)
	if err != nil || year < 2000 || year > 3000 {
		return 0, false
	}
	return year, true
}

func (repo *WrappedRepository) findCampaign(year int) (models.WrappedCampaign, error) {
	var c models.WrappedCampaign
	err := repo.DB.Where("year = ?", year).First(&c).Error
	return c, err
}

// GET /api/admin/wrapped?year=2026
func (repo *WrappedRepository) GetCampaign(w http.ResponseWriter, r *http.Request) {
	year, ok := yearParam(r, repo.now().Year())
	if !ok {
		respond.RespondError(w, http.StatusBadRequest, "invalid year")
		return
	}
	c, err := repo.findCampaign(year)
	if errors.Is(err, gorm.ErrRecordNotFound) {
		respond.RespondJSON(w, http.StatusOK, wrappedCampaignResponse{Year: year})
		return
	}
	if err != nil {
		respond.RespondError(w, http.StatusInternalServerError, "failed to load campaign")
		return
	}
	respond.RespondJSON(w, http.StatusOK, repo.campaignResponse(c))
}

// POST /api/admin/wrapped/generate  (form: year)
// (Re)computes every user's report for the year. Seen state is preserved, so
// regenerating mid-campaign does not bring the banner back.
func (repo *WrappedRepository) Generate(w http.ResponseWriter, r *http.Request) {
	year, ok := yearParam(r, repo.now().Year())
	if !ok {
		respond.RespondError(w, http.StatusBadRequest, "invalid year")
		return
	}
	c, err := repo.GenerateYear(year)
	if err != nil {
		log.Printf("wrapped: generate %d failed: %v", year, err)
		respond.RespondError(w, http.StatusInternalServerError, "failed to generate wrapped")
		return
	}
	respond.RespondJSON(w, http.StatusOK, repo.campaignResponse(c))
}

// GenerateYear computes and stores all reports for the year.
func (repo *WrappedRepository) GenerateYear(year int) (models.WrappedCampaign, error) {
	generatedAt := repo.now().UTC()
	input, err := repo.loadInput(year, generatedAt)
	if err != nil {
		return models.WrappedCampaign{}, err
	}
	reports := buildWrappedReports(input)

	var campaign models.WrappedCampaign
	err = repo.DB.Transaction(func(tx *gorm.DB) error {
		keep := make([]uint, 0, len(reports))
		for userID, report := range reports {
			data, err := json.Marshal(report)
			if err != nil {
				return err
			}
			row := models.WrappedReport{Year: year, UserID: userID, Data: string(data)}
			err = tx.Clauses(clause.OnConflict{
				Columns:   []clause.Column{{Name: "year"}, {Name: "user_id"}},
				DoUpdates: clause.Assignments(map[string]any{"data": string(data), "updated_at": generatedAt, "deleted_at": nil}),
			}).Create(&row).Error
			if err != nil {
				return err
			}
			keep = append(keep, userID)
		}
		// Users who no longer have listens (e.g. their tracks were deleted)
		// lose their stale report.
		del := tx.Unscoped().Where("year = ?", year)
		if len(keep) > 0 {
			del = del.Where("user_id NOT IN ?", keep)
		}
		if err := del.Delete(&models.WrappedReport{}).Error; err != nil {
			return err
		}

		if err := tx.Where(models.WrappedCampaign{Year: year}).FirstOrCreate(&campaign).Error; err != nil {
			return err
		}
		campaign.GeneratedAt = &generatedAt
		campaign.ReportsCount = len(reports)
		return tx.Save(&campaign).Error
	})
	return campaign, err
}

func (repo *WrappedRepository) loadInput(year int, generatedAt time.Time) (wrappedInput, error) {
	from := time.Date(year, 1, 1, 0, 0, 0, 0, time.UTC)
	to := from.AddDate(1, 0, 0)
	in := wrappedInput{
		Year:            year,
		GeneratedAt:     generatedAt,
		Tracks:          map[string]wrappedTrackInfo{},
		Artists:         map[string]wrappedArtistInfo{},
		FavouritesAdded: map[uint]int{},
	}

	var listens []models.ListenEvent
	err := repo.DB.
		Where("started_at >= ? AND started_at < ?", from, to).
		Order("started_at ASC").
		Find(&listens).Error
	if err != nil {
		return in, err
	}
	trackIDs := map[string]bool{}
	for _, l := range listens {
		in.Listens = append(in.Listens, wrappedListen{
			UserID: l.UserID, TrackID: l.TrackID, DurationMs: l.DurationMs, StartedAt: l.StartedAt,
		})
		trackIDs[l.TrackID] = true
	}

	var tracks []models.Track
	if err := repo.DB.Where("deleted_at IS NULL").Find(&tracks).Error; err != nil {
		return in, err
	}
	in.LibraryTracks = len(tracks)
	for _, t := range tracks {
		if !trackIDs[t.Id] {
			continue
		}
		in.Tracks[t.Id] = wrappedTrackInfo{
			ID: t.Id, Title: t.Title, Artist: t.Artist, Cover: t.Cover, Duration: t.Duration, UpdatedAt: t.UpdatedAt,
		}
	}

	type link struct {
		ArtistID string
		TrackID  string
	}
	var links []link
	if err := repo.DB.Raw("SELECT artist_id, track_id FROM artist_tracks").Scan(&links).Error; err != nil {
		return in, err
	}
	linkedArtists := map[string]bool{}
	for _, l := range links {
		info, ok := in.Tracks[l.TrackID]
		if !ok {
			continue
		}
		info.ArtistIDs = append(info.ArtistIDs, l.ArtistID)
		in.Tracks[l.TrackID] = info
		linkedArtists[l.ArtistID] = true
	}

	// The library can hold the same artist twice (e.g. one row NFC- and one
	// NFD-encoded), so artists are merged by normalised name. The row with an
	// image represents the merged artist.
	aliasOf := map[string]string{}
	if len(linkedArtists) > 0 {
		ids := make([]string, 0, len(linkedArtists))
		for id := range linkedArtists {
			ids = append(ids, id)
		}
		var artists []models.Artist
		if err := repo.DB.Where("id IN ? AND deleted_at IS NULL", ids).Order("id").Find(&artists).Error; err != nil {
			return in, err
		}
		for _, a := range artists {
			key := artistKey(a.Name)
			aliasOf[a.Id] = key
			image := ""
			if a.Image != nil {
				image = *a.Image
			}
			if existing, ok := in.Artists[key]; ok && (existing.Image != "" || image == "") {
				continue
			}
			in.Artists[key] = wrappedArtistInfo{ID: a.Id, Name: norm.NFC.String(a.Name), Image: image, UpdatedAt: a.UpdatedAt}
		}
	}

	for id, info := range in.Tracks {
		seen := map[string]bool{}
		keys := []string{}
		for _, artistID := range info.ArtistIDs {
			if key, ok := aliasOf[artistID]; ok && !seen[key] {
				seen[key] = true
				keys = append(keys, key)
			}
		}
		// Tracks without linked artists fall back to their display artist
		// string, split into individual names.
		if len(keys) == 0 {
			for _, name := range splitArtistNames(info.Artist) {
				key := artistKey(name)
				if seen[key] {
					continue
				}
				seen[key] = true
				keys = append(keys, key)
				if _, ok := in.Artists[key]; !ok {
					in.Artists[key] = wrappedArtistInfo{Name: norm.NFC.String(name)}
				}
			}
		}
		info.ArtistIDs = keys
		in.Tracks[id] = info
	}

	type favCount struct {
		UserID uint
		Count  int
	}
	var favs []favCount
	err = repo.DB.Model(&models.Favourite{}).
		Select("user_id, COUNT(*) AS count").
		Where("created_at >= ? AND created_at < ?", from, to).
		Group("user_id").
		Scan(&favs).Error
	if err != nil {
		return in, err
	}
	for _, f := range favs {
		in.FavouritesAdded[f.UserID] = f.Count
	}

	return in, nil
}

type publishPayload struct {
	Year           int    `json:"year"`
	AvailableUntil string `json:"available_until"`
}

// POST /api/admin/wrapped/publish  (json: {year, available_until RFC3339})
// Sends the banner signal: users with a report see it until available_until.
func (repo *WrappedRepository) Publish(w http.ResponseWriter, r *http.Request) {
	var p publishPayload
	if err := json.NewDecoder(r.Body).Decode(&p); err != nil {
		respond.RespondError(w, http.StatusBadRequest, "invalid request body")
		return
	}
	until, err := time.Parse(time.RFC3339, p.AvailableUntil)
	if err != nil {
		respond.RespondError(w, http.StatusBadRequest, "invalid available_until")
		return
	}
	if !until.After(repo.now()) {
		respond.RespondError(w, http.StatusBadRequest, "available_until must be in the future")
		return
	}
	c, err := repo.findCampaign(p.Year)
	if err != nil || c.GeneratedAt == nil {
		respond.RespondError(w, http.StatusConflict, "generate the reports first")
		return
	}

	err = repo.DB.Transaction(func(tx *gorm.DB) error {
		// Only one year is live at a time.
		if err := tx.Model(&models.WrappedCampaign{}).
			Where("year <> ? AND published_at IS NOT NULL", p.Year).
			Update("published_at", nil).Error; err != nil {
			return err
		}
		now := repo.now().UTC()
		if c.PublishedAt == nil {
			c.PublishedAt = &now
		}
		until = until.UTC()
		c.AvailableUntil = &until
		return tx.Save(&c).Error
	})
	if err != nil {
		respond.RespondError(w, http.StatusInternalServerError, "failed to publish wrapped")
		return
	}
	respond.RespondJSON(w, http.StatusOK, repo.campaignResponse(c))
}

// POST /api/admin/wrapped/unpublish  (form: year)
func (repo *WrappedRepository) Unpublish(w http.ResponseWriter, r *http.Request) {
	year, ok := yearParam(r, repo.now().Year())
	if !ok {
		respond.RespondError(w, http.StatusBadRequest, "invalid year")
		return
	}
	c, err := repo.findCampaign(year)
	if err != nil {
		respond.RespondError(w, http.StatusNotFound, "campaign not found")
		return
	}
	c.PublishedAt = nil
	if err := repo.DB.Model(&c).Update("published_at", nil).Error; err != nil {
		respond.RespondError(w, http.StatusInternalServerError, "failed to unpublish wrapped")
		return
	}
	respond.RespondJSON(w, http.StatusOK, repo.campaignResponse(c))
}

// GET /api/admin/wrapped/preview?year=2026
// The admin's own report, regardless of whether the campaign is live.
func (repo *WrappedRepository) Preview(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFromContext(r.Context())
	if !ok {
		respond.RespondError(w, http.StatusUnauthorized, "unauthorized")
		return
	}
	year, ok := yearParam(r, repo.now().Year())
	if !ok {
		respond.RespondError(w, http.StatusBadRequest, "invalid year")
		return
	}
	var report models.WrappedReport
	if err := repo.DB.Where("year = ? AND user_id = ?", year, user.ID).First(&report).Error; err != nil {
		respond.RespondError(w, http.StatusNotFound, "no report for this year")
		return
	}
	respond.RespondJSON(w, http.StatusOK, userWrappedResponse{
		Available: true,
		Year:      year,
		Seen:      report.SeenAt != nil,
		Report:    json.RawMessage(report.Data),
	})
}

// liveCampaign returns the campaign users can currently see, if any.
func (repo *WrappedRepository) liveCampaign() (*models.WrappedCampaign, error) {
	var c models.WrappedCampaign
	err := repo.DB.
		Where("published_at IS NOT NULL AND available_until > ?", repo.now().UTC()).
		Order("year DESC").
		First(&c).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &c, nil
}

// GET /api/user/wrapped
// {available:false} unless a live campaign has a report for this user.
func (repo *WrappedRepository) GetMine(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFromContext(r.Context())
	if !ok {
		respond.RespondError(w, http.StatusUnauthorized, "unauthorized")
		return
	}
	c, err := repo.liveCampaign()
	if err != nil {
		respond.RespondError(w, http.StatusInternalServerError, "failed to load wrapped")
		return
	}
	if c == nil {
		respond.RespondJSON(w, http.StatusOK, userWrappedResponse{})
		return
	}
	var report models.WrappedReport
	err = repo.DB.Where("year = ? AND user_id = ?", c.Year, user.ID).First(&report).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		respond.RespondJSON(w, http.StatusOK, userWrappedResponse{})
		return
	}
	if err != nil {
		respond.RespondError(w, http.StatusInternalServerError, "failed to load wrapped")
		return
	}
	respond.RespondJSON(w, http.StatusOK, userWrappedResponse{
		Available:      true,
		Year:           c.Year,
		AvailableUntil: c.AvailableUntil,
		Seen:           report.SeenAt != nil,
		Report:         json.RawMessage(report.Data),
	})
}

// POST /api/user/wrapped/seen
// Hides the banner for this user; Wrapped stays available from settings.
func (repo *WrappedRepository) MarkSeen(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFromContext(r.Context())
	if !ok {
		respond.RespondError(w, http.StatusUnauthorized, "unauthorized")
		return
	}
	c, err := repo.liveCampaign()
	if err != nil {
		respond.RespondError(w, http.StatusInternalServerError, "failed to load wrapped")
		return
	}
	if c == nil {
		respond.RespondError(w, http.StatusNotFound, "no live wrapped")
		return
	}
	err = repo.DB.Model(&models.WrappedReport{}).
		Where("year = ? AND user_id = ? AND seen_at IS NULL", c.Year, user.ID).
		Update("seen_at", repo.now().UTC()).Error
	if err != nil {
		respond.RespondError(w, http.StatusInternalServerError, "failed to mark wrapped seen")
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
