package repositories

import (
	"os"
	"path/filepath"
	"testing"

	"github.com/Lereena/server_basement_music/config"
	"github.com/Lereena/server_basement_music/models"
	"gorm.io/driver/sqlite"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

func newTracksRepoWithFiles(t *testing.T, files ...string) *TracksRepository {
	t.Helper()
	dir := t.TempDir()
	db, err := gorm.Open(
		sqlite.Open(filepath.Join(dir, "tracks.db")),
		&gorm.Config{Logger: logger.Default.LogMode(logger.Silent)},
	)
	if err != nil {
		t.Fatalf("open sqlite: %v", err)
	}
	if err := db.AutoMigrate(&models.Track{}); err != nil {
		t.Fatalf("migrate tracks: %v", err)
	}

	musicDir := filepath.Join(dir, "music")
	if err := os.Mkdir(musicDir, 0755); err != nil {
		t.Fatalf("mkdir music: %v", err)
	}
	for _, name := range files {
		if err := os.WriteFile(filepath.Join(musicDir, name), []byte("audio"), 0644); err != nil {
			t.Fatalf("write %s: %v", name, err)
		}
	}

	return &TracksRepository{DB: db, Cfg: &config.Config{MusicPath: musicDir}}
}

func fileExists(t *testing.T, repo *TracksRepository, name string) bool {
	t.Helper()
	_, err := os.Stat(filepath.Join(repo.Cfg.MusicPath, name))
	return err == nil
}

func TestRemoveTrackFilesDeletesUnreferencedFile(t *testing.T) {
	repo := newTracksRepoWithFiles(t, "Artist - Song.mp3", "Other - Tune.mp3")

	repo.removeTrackFiles("Artist - Song.mp3")

	if fileExists(t, repo, "Artist - Song.mp3") {
		t.Fatal("unreferenced file was kept, want it deleted")
	}
	if !fileExists(t, repo, "Other - Tune.mp3") {
		t.Fatal("unrelated file was deleted")
	}
}

func TestRemoveTrackFilesKeepsFileUsedByAnotherTrack(t *testing.T) {
	repo := newTracksRepoWithFiles(t, "Artist - Song.mp3")
	// A second record pointing at the same file survives the deletion.
	repo.DB.Create(&models.Track{Id: "other", Url: "Artist - Song.mp3"})

	repo.removeTrackFiles("Artist - Song.mp3")

	if !fileExists(t, repo, "Artist - Song.mp3") {
		t.Fatal("file still used by another track was deleted")
	}
}

func TestRemoveTrackFilesKeepsOnlyReferencedDashVariant(t *testing.T) {
	repo := newTracksRepoWithFiles(t, "Artist - Song.mp3", "Artist — Song.mp3")
	repo.DB.Create(&models.Track{Id: "other", Url: "Artist — Song.mp3"})

	repo.removeTrackFiles("Artist - Song.mp3")

	if fileExists(t, repo, "Artist - Song.mp3") {
		t.Fatal("unreferenced dash variant was kept, want it deleted")
	}
	if !fileExists(t, repo, "Artist — Song.mp3") {
		t.Fatal("dash variant used by another track was deleted")
	}
}
