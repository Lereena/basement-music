package models

import "gorm.io/gorm"

// PlaylistID references Playlist.Id (string UUID), not the auto-increment primary key.
type FavouritePlaylist struct {
	gorm.Model
	UserID     uint   `gorm:"not null;index"`
	PlaylistID string `gorm:"not null;index"`
}
