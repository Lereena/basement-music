package repositories

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"
	"time"

	"github.com/Lereena/server_basement_music/middleware"
	"github.com/Lereena/server_basement_music/models"
	"gorm.io/driver/sqlite"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

var wrappedNow = time.Date(2026, 12, 7, 12, 0, 0, 0, time.UTC)

func newWrappedRepo(t *testing.T) *WrappedRepository {
	t.Helper()
	db, err := gorm.Open(
		sqlite.Open(filepath.Join(t.TempDir(), "wrapped.db")),
		&gorm.Config{Logger: logger.Default.LogMode(logger.Silent)},
	)
	if err != nil {
		t.Fatalf("open sqlite: %v", err)
	}
	if err := db.AutoMigrate(&models.User{}, &models.Track{}, &models.ListenEvent{}, &models.Favourite{}); err != nil {
		t.Fatalf("migrate: %v", err)
	}
	for _, stmt := range []string{
		`CREATE TABLE artists (id text primary key, name text, image text, description text,
			created_at datetime, updated_at datetime, deleted_at datetime)`,
		`CREATE TABLE artist_tracks (artist_id text, track_id text, primary key (artist_id, track_id))`,
	} {
		if err := db.Exec(stmt).Error; err != nil {
			t.Fatalf("create table: %v", err)
		}
	}
	repo := &WrappedRepository{DB: db, Now: func() time.Time { return wrappedNow }}
	repo.Init()
	return repo
}

type wrappedFixture struct {
	repo  *WrappedRepository
	alice *models.User
	bob   *models.User
	carol *models.User
}

// Alice: heavy listener of Artist A (track a1 on repeat), plus a gem only she plays.
// Bob: moderate, mostly Artist B. Carol: light, Artist A.
func seedWrapped(t *testing.T) wrappedFixture {
	t.Helper()
	repo := newWrappedRepo(t)
	db := repo.DB

	users := []*models.User{
		{FirebaseUID: "a", Email: "alice@x", Role: "admin"},
		{FirebaseUID: "b", Email: "bob@x"},
		{FirebaseUID: "c", Email: "carol@x"},
	}
	for _, u := range users {
		if err := db.Create(u).Error; err != nil {
			t.Fatalf("create user: %v", err)
		}
	}

	for _, tr := range []models.Track{
		{Id: "a1", Title: "Alpha One", Artist: "Artist A", Duration: 200},
		{Id: "a2", Title: "Alpha Two", Artist: "Artist A", Duration: 180},
		{Id: "b1", Title: "Beta One", Artist: "Artist B", Duration: 240},
		{Id: "gem", Title: "Hidden", Artist: "Loner", Duration: 210},
	} {
		if err := db.Create(&tr).Error; err != nil {
			t.Fatalf("create track: %v", err)
		}
	}
	db.Exec(`INSERT INTO artists (id, name, image) VALUES ('A', 'Artist A', '/api/artist/A/image'), ('B', 'Artist B', NULL)`)
	db.Exec(`INSERT INTO artist_tracks VALUES ('A', 'a1'), ('A', 'a2'), ('B', 'b1')`)
	// "gem" has no linked artist → falls back to its artist string.

	n := 0
	listen := func(u *models.User, track string, at time.Time, minutes int) {
		n++
		ev := models.ListenEvent{
			UserID: u.ID, TrackID: track, DurationMs: int64(minutes) * 60000, StartedAt: at,
			ClientEventID: track + at.String() + string(rune('a'+n%26)) + time.Duration(n).String(),
		}
		if err := db.Create(&ev).Error; err != nil {
			t.Fatalf("create listen: %v", err)
		}
	}
	day := func(m time.Month, d, h int) time.Time { return time.Date(2026, m, d, h, 0, 0, 0, time.UTC) }

	alice, bob, carol := users[0], users[1], users[2]
	// Alice: a1 ×4 on Mar 3 (on repeat), a2, gem ×2, streak Mar 3–5.
	for i := 0; i < 4; i++ {
		listen(alice, "a1", day(3, 3, 22).Add(time.Duration(i)*5*time.Minute), 3)
	}
	listen(alice, "a2", day(3, 4, 23), 3)
	listen(alice, "gem", day(3, 5, 23), 4)
	listen(alice, "gem", day(6, 1, 23), 4)
	listen(alice, "b1", day(1, 2, 8), 4) // first listen of the year
	// Bob: b1 ×3, a1 ×1.
	listen(bob, "b1", day(2, 1, 9), 4)
	listen(bob, "b1", day(2, 8, 9), 4)
	listen(bob, "b1", day(2, 15, 9), 4)
	listen(bob, "a1", day(2, 16, 9), 3)
	// Carol: a2 ×1.
	listen(carol, "a2", day(5, 5, 12), 3)
	// Outside the year — ignored.
	listen(carol, "a1", time.Date(2025, 12, 31, 23, 0, 0, 0, time.UTC), 30)

	db.Create(&models.Favourite{UserID: alice.ID, TrackID: "a1"})

	return wrappedFixture{repo: repo, alice: alice, bob: bob, carol: carol}
}

func withUser(req *http.Request, u *models.User) *http.Request {
	return req.WithContext(context.WithValue(req.Context(), middleware.UserContextKey, u))
}

func getMine(t *testing.T, repo *WrappedRepository, u *models.User) (userWrappedResponse, wrappedReportData) {
	t.Helper()
	w := httptest.NewRecorder()
	repo.GetMine(w, withUser(httptest.NewRequest(http.MethodGet, "/user/wrapped", nil), u))
	if w.Code != http.StatusOK {
		t.Fatalf("GetMine status = %d", w.Code)
	}
	var resp userWrappedResponse
	if err := json.NewDecoder(w.Body).Decode(&resp); err != nil {
		t.Fatalf("decode: %v", err)
	}
	var report wrappedReportData
	if resp.Report != nil {
		if err := json.Unmarshal(resp.Report, &report); err != nil {
			t.Fatalf("decode report: %v", err)
		}
	}
	return resp, report
}

func publish(t *testing.T, repo *WrappedRepository, year int, until time.Time) int {
	t.Helper()
	body, _ := json.Marshal(publishPayload{Year: year, AvailableUntil: until.Format(time.RFC3339)})
	w := httptest.NewRecorder()
	repo.Publish(w, httptest.NewRequest(http.MethodPost, "/admin/wrapped/publish", bytes.NewReader(body)))
	return w.Code
}

func TestWrappedGenerateComputesReports(t *testing.T) {
	f := seedWrapped(t)
	c, err := f.repo.GenerateYear(2026)
	if err != nil {
		t.Fatalf("generate: %v", err)
	}
	if c.ReportsCount != 3 || c.GeneratedAt == nil {
		t.Fatalf("campaign = %+v, want 3 reports", c)
	}

	var row models.WrappedReport
	f.repo.DB.Where("user_id = ?", f.alice.ID).First(&row)
	var r wrappedReportData
	if err := json.Unmarshal([]byte(row.Data), &r); err != nil {
		t.Fatalf("decode: %v", err)
	}

	if r.TotalMinutes != 4*3+3+4+4+4 || r.Listens != 8 {
		t.Errorf("totals = %d min / %d listens", r.TotalMinutes, r.Listens)
	}
	if r.TopTracks[0].ID != "a1" || r.TopTracks[0].Plays != 4 {
		t.Errorf("top track = %+v", r.TopTracks[0])
	}
	if r.TopArtists[0].ID != "A" || r.TopArtists[0].Minutes != 15 || r.TopArtists[0].TopTrack.ID != "a1" {
		t.Errorf("top artist = %+v", r.TopArtists[0])
	}
	if r.TopArtists[0].Image != "/api/artist/A/image" {
		t.Errorf("artist image = %q", r.TopArtists[0].Image)
	}
	foundLoner := false
	for _, a := range r.TopArtists {
		if a.Name == "Loner" && a.ID == "" {
			foundLoner = true
		}
	}
	if !foundLoner {
		t.Errorf("unlinked track artist missing from top artists: %+v", r.TopArtists)
	}
	if r.FirstListen == nil || r.FirstListen.Track.ID != "b1" {
		t.Errorf("first listen = %+v", r.FirstListen)
	}
	if r.OnRepeat == nil || r.OnRepeat.Track.ID != "a1" || r.OnRepeat.Plays != 4 {
		t.Errorf("on repeat = %+v", r.OnRepeat)
	}
	if r.BiggestDay == nil || r.BiggestDay.Date != "2026-03-03" || r.BiggestDay.Minutes != 12 {
		t.Errorf("biggest day = %+v", r.BiggestDay)
	}
	if r.LongestStreak != 3 || r.ActiveDays != 5 {
		t.Errorf("streak = %d, active days = %d", r.LongestStreak, r.ActiveDays)
	}
	if r.Monthly[2] != 19 {
		t.Errorf("march minutes = %d", r.Monthly[2])
	}
	// Mar 3 2026 is a Tuesday (weekday index 1), 22:00 UTC.
	if r.HourOfWeekUTC[1*24+22] != 12 {
		t.Errorf("hour of week = %d", r.HourOfWeekUTC[1*24+22])
	}
	if r.FavouritesAdded != 1 || r.LibraryTracks != 4 {
		t.Errorf("favourites = %d, library = %d", r.FavouritesAdded, r.LibraryTracks)
	}

	cm := r.Community
	if cm.Listeners != 3 || cm.Rank != 1 || cm.TopPercent != 34 || cm.BeatPercent != 100 {
		t.Errorf("community rank = %+v", cm)
	}
	if cm.AvgMinutes != (27+15+3)/3 {
		t.Errorf("avg minutes = %d", cm.AvgMinutes)
	}
	if cm.HiddenGem == nil || cm.HiddenGem.Track.ID != "gem" || cm.HiddenGem.OtherListeners != 0 {
		t.Errorf("hidden gem = %+v", cm.HiddenGem)
	}
	if cm.TopArtist == nil || cm.TopArtist.ID != "A" {
		t.Errorf("community top artist = %+v", cm.TopArtist)
	}
	if cm.TopArtistFan != 2 {
		t.Errorf("top artist fans = %d, want 2 (bob and carol)", cm.TopArtistFan)
	}
	if cm.TasteMatch == nil || *cm.TasteMatch <= 0 || *cm.TasteMatch > 100 {
		t.Errorf("taste match = %v", cm.TasteMatch)
	}
}

func TestWrappedUserVisibilityFollowsCampaign(t *testing.T) {
	f := seedWrapped(t)

	if resp, _ := getMine(t, f.repo, f.alice); resp.Available {
		t.Fatalf("available before generate")
	}
	if code := publish(t, f.repo, 2026, wrappedNow.AddDate(0, 1, 0)); code != http.StatusConflict {
		t.Fatalf("publish before generate = %d, want 409", code)
	}
	if _, err := f.repo.GenerateYear(2026); err != nil {
		t.Fatal(err)
	}
	if resp, _ := getMine(t, f.repo, f.alice); resp.Available {
		t.Fatalf("available before publish")
	}
	if code := publish(t, f.repo, 2026, wrappedNow.Add(-time.Hour)); code != http.StatusBadRequest {
		t.Fatalf("publish with past date = %d, want 400", code)
	}
	until := wrappedNow.AddDate(0, 1, 0)
	if code := publish(t, f.repo, 2026, until); code != http.StatusOK {
		t.Fatalf("publish = %d", code)
	}

	resp, report := getMine(t, f.repo, f.bob)
	if !resp.Available || resp.Seen || resp.Year != 2026 || !resp.AvailableUntil.Equal(until) {
		t.Fatalf("bob response = %+v", resp)
	}
	if report.TopTracks[0].ID != "b1" || report.Community.Rank != 2 {
		t.Fatalf("bob report = %+v", report)
	}

	// Seen hides the banner but keeps Wrapped available.
	w := httptest.NewRecorder()
	f.repo.MarkSeen(w, withUser(httptest.NewRequest(http.MethodPost, "/user/wrapped/seen", nil), f.bob))
	if w.Code != http.StatusNoContent {
		t.Fatalf("mark seen = %d", w.Code)
	}
	if resp, _ := getMine(t, f.repo, f.bob); !resp.Available || !resp.Seen {
		t.Fatalf("after seen = %+v", resp)
	}
	if resp, _ := getMine(t, f.repo, f.alice); resp.Seen {
		t.Fatalf("seen leaked to another user")
	}

	// Regenerating keeps seen state.
	if _, err := f.repo.GenerateYear(2026); err != nil {
		t.Fatal(err)
	}
	if resp, _ := getMine(t, f.repo, f.bob); !resp.Seen {
		t.Fatalf("regenerate reset seen")
	}

	// A user without listens has no Wrapped.
	dave := &models.User{FirebaseUID: "d", Email: "dave@x"}
	f.repo.DB.Create(dave)
	if resp, _ := getMine(t, f.repo, dave); resp.Available {
		t.Fatalf("dave has wrapped without listens")
	}

	// Expires after available_until.
	f.repo.Now = func() time.Time { return until.Add(time.Minute) }
	if resp, _ := getMine(t, f.repo, f.alice); resp.Available {
		t.Fatalf("available after end date")
	}
}

func TestWrappedUnpublishHidesIt(t *testing.T) {
	f := seedWrapped(t)
	if _, err := f.repo.GenerateYear(2026); err != nil {
		t.Fatal(err)
	}
	publish(t, f.repo, 2026, wrappedNow.AddDate(0, 1, 0))

	w := httptest.NewRecorder()
	f.repo.Unpublish(w, httptest.NewRequest(http.MethodPost, "/admin/wrapped/unpublish?year=2026", nil))
	if w.Code != http.StatusOK {
		t.Fatalf("unpublish = %d", w.Code)
	}
	if resp, _ := getMine(t, f.repo, f.alice); resp.Available {
		t.Fatalf("available after unpublish")
	}

	// Admin preview still works.
	w = httptest.NewRecorder()
	f.repo.Preview(w, withUser(httptest.NewRequest(http.MethodGet, "/admin/wrapped/preview?year=2026", nil), f.alice))
	if w.Code != http.StatusOK {
		t.Fatalf("preview = %d", w.Code)
	}
}

func TestWrappedRegenerateDropsUsersWithoutListens(t *testing.T) {
	f := seedWrapped(t)
	if _, err := f.repo.GenerateYear(2026); err != nil {
		t.Fatal(err)
	}
	f.repo.DB.Unscoped().Where("user_id = ?", f.carol.ID).Delete(&models.ListenEvent{})
	c, err := f.repo.GenerateYear(2026)
	if err != nil {
		t.Fatal(err)
	}
	var count int64
	f.repo.DB.Model(&models.WrappedReport{}).Where("year = 2026").Count(&count)
	if c.ReportsCount != 2 || count != 2 {
		t.Fatalf("reports = %d / rows = %d, want 2", c.ReportsCount, count)
	}
}

func TestWrappedMergesDuplicateArtists(t *testing.T) {
	repo := newWrappedRepo(t)
	db := repo.DB
	user := &models.User{FirebaseUID: "u", Email: "u@x"}
	db.Create(user)

	nfc, nfd := "Käärijä", "Käärijä"
	for _, tr := range []models.Track{
		{Id: "t1", Title: "One", Artist: nfc, Duration: 200},
		{Id: "t2", Title: "Two", Artist: nfd, Duration: 200},
		{Id: "t3", Title: "Three", Artist: nfc + ", Vinttikoira", Duration: 200}, // no linked artist
		{Id: "t4", Title: "Four", Artist: "Joost", Duration: 200},
	} {
		db.Create(&tr)
	}
	db.Exec(`INSERT INTO artists (id, name, image) VALUES ('k1', ?, NULL), ('k2', ?, '/api/artist/k2/image'), ('j', 'Joost', NULL)`, nfc, nfd)
	db.Exec(`INSERT INTO artist_tracks VALUES ('k1', 't1'), ('k2', 't2'), ('j', 't4')`)

	at := time.Date(2026, 3, 1, 12, 0, 0, 0, time.UTC)
	for i, track := range []string{"t1", "t2", "t3", "t4", "t4"} {
		db.Create(&models.ListenEvent{
			UserID: user.ID, TrackID: track, DurationMs: 120000, StartedAt: at.Add(time.Duration(i) * time.Hour),
			ClientEventID: "e" + track + time.Duration(i).String(),
		})
	}

	if _, err := repo.GenerateYear(2026); err != nil {
		t.Fatal(err)
	}
	var row models.WrappedReport
	db.First(&row)
	var r wrappedReportData
	json.Unmarshal([]byte(row.Data), &r)

	top := r.TopArtists[0]
	if top.Name != nfc || top.Plays != 3 || top.ID != "k2" || top.Image != "/api/artist/k2/image" {
		t.Fatalf("top artist = %+v, want merged Käärijä with 3 plays represented by k2", top)
	}
	names := map[string]int{}
	for _, a := range r.TopArtists {
		names[a.Name]++
	}
	if names[nfc] != 1 || names["Vinttikoira"] != 1 || names["Joost"] != 1 || r.DistinctArtists != 3 {
		t.Fatalf("artists = %+v (distinct %d)", r.TopArtists, r.DistinctArtists)
	}
}
