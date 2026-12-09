package repositories

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"

	"github.com/Lereena/server_basement_music/middleware"
	"github.com/Lereena/server_basement_music/models"
	"github.com/gorilla/mux"
	"gorm.io/driver/sqlite"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

func newFavouritesTestDB(t *testing.T) *gorm.DB {
	t.Helper()
	db, err := gorm.Open(
		sqlite.Open(filepath.Join(t.TempDir(), "favs.db")),
		&gorm.Config{Logger: logger.Default.LogMode(logger.Silent)},
	)
	if err != nil {
		t.Fatalf("open sqlite: %v", err)
	}
	if err := db.AutoMigrate(&models.Track{}, &models.Playlist{}, &models.PlaylistTrack{}, &models.FavouritePlaylist{}); err != nil {
		t.Fatalf("migrate: %v", err)
	}
	return db
}

func favRequest(method, path string, vars map[string]string, user *models.User) *http.Request {
	r := httptest.NewRequest(method, path, nil)
	r = r.WithContext(context.WithValue(r.Context(), middleware.UserContextKey, user))
	return mux.SetURLVars(r, vars)
}

func getFavouritePlaylistIDs(t *testing.T, repo *FavouritesRepository, user *models.User) []string {
	t.Helper()
	w := httptest.NewRecorder()
	repo.GetFavouritePlaylists(w, favRequest("GET", "/user/favourites/playlists", nil, user))
	var playlists []models.Playlist
	if err := json.NewDecoder(w.Body).Decode(&playlists); err != nil {
		t.Fatalf("decode: %v", err)
	}
	ids := make([]string, len(playlists))
	for i, p := range playlists {
		ids[i] = p.Id
	}
	return ids
}

func TestFavouritePlaylistsAddListRemove(t *testing.T) {
	db := newFavouritesTestDB(t)
	db.Create(&models.Playlist{Id: "p1", Title: "One"})
	db.Create(&models.Playlist{Id: "p2", Title: "Two"})
	repo := &FavouritesRepository{DB: db}
	alice := &models.User{}
	alice.ID = 1
	bob := &models.User{}
	bob.ID = 2

	for _, id := range []string{"p1", "p2", "p1"} {
		w := httptest.NewRecorder()
		repo.AddFavouritePlaylist(w, favRequest("POST", "/", map[string]string{"playlistId": id}, alice))
		if w.Code != http.StatusCreated {
			t.Fatalf("add %s: status %d", id, w.Code)
		}
	}

	if got := getFavouritePlaylistIDs(t, repo, alice); len(got) != 2 {
		t.Fatalf("alice favourites = %v, want 2 entries without duplicates", got)
	}
	if got := getFavouritePlaylistIDs(t, repo, bob); len(got) != 0 {
		t.Fatalf("bob favourites = %v, want none", got)
	}

	w := httptest.NewRecorder()
	repo.RemoveFavouritePlaylist(w, favRequest("DELETE", "/", map[string]string{"playlistId": "p1"}, alice))
	if got := getFavouritePlaylistIDs(t, repo, alice); len(got) != 1 || got[0] != "p2" {
		t.Fatalf("after remove = %v, want [p2]", got)
	}
}

func TestAddFavouritePlaylistUnknownPlaylist(t *testing.T) {
	repo := &FavouritesRepository{DB: newFavouritesTestDB(t)}
	user := &models.User{}
	user.ID = 1

	w := httptest.NewRecorder()
	repo.AddFavouritePlaylist(w, favRequest("POST", "/", map[string]string{"playlistId": "missing"}, user))
	if w.Code != http.StatusNotFound {
		t.Fatalf("status = %d, want 404", w.Code)
	}
}

func TestDeletePlaylistUnknownReturnsNotFound(t *testing.T) {
	db := newFavouritesTestDB(t)
	db.Create(&models.FavouritePlaylist{UserID: 1, PlaylistID: "missing"})
	repo := &PlaylistsRepository{DB: db}

	w := httptest.NewRecorder()
	repo.DeletePlaylist(w, mux.SetURLVars(httptest.NewRequest("DELETE", "/", nil), map[string]string{"id": "missing"}))

	if w.Code != http.StatusNotFound {
		t.Fatalf("status = %d, want 404", w.Code)
	}
	var count int64
	db.Model(&models.FavouritePlaylist{}).Count(&count)
	if count != 1 {
		t.Fatalf("favourite rows = %d, want untouched (1)", count)
	}
}

func TestDeletePlaylistRemovesFavourites(t *testing.T) {
	db := newFavouritesTestDB(t)
	db.Create(&models.Playlist{Id: "p1", Title: "One"})
	db.Create(&models.FavouritePlaylist{UserID: 1, PlaylistID: "p1"})
	repo := &PlaylistsRepository{DB: db}

	w := httptest.NewRecorder()
	repo.DeletePlaylist(w, mux.SetURLVars(httptest.NewRequest("DELETE", "/", nil), map[string]string{"id": "p1"}))

	if w.Code != http.StatusOK {
		t.Fatalf("status = %d, want 200", w.Code)
	}
	var count int64
	db.Model(&models.FavouritePlaylist{}).Count(&count)
	if count != 0 {
		t.Fatalf("favourite rows = %d, want 0", count)
	}
}
