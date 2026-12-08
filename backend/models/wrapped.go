package models

import (
	"time"

	"gorm.io/gorm"
)

// WrappedCampaign is the admin-controlled lifecycle of one year's Wrapped:
// reports are generated, then published (the "banner" signal) until
// AvailableUntil.
type WrappedCampaign struct {
	gorm.Model
	Year           int `gorm:"not null;uniqueIndex"`
	GeneratedAt    *time.Time
	ReportsCount   int `gorm:"not null;default:0"`
	PublishedAt    *time.Time
	AvailableUntil *time.Time
}

// WrappedReport holds one user's precomputed Wrapped for a year. Data is the
// JSON-encoded report so the app gets exactly what was prepared at generation
// time, independent of later library edits.
type WrappedReport struct {
	gorm.Model
	Year   int    `gorm:"not null;uniqueIndex:idx_wrapped_year_user"`
	UserID uint   `gorm:"not null;uniqueIndex:idx_wrapped_year_user"`
	Data   string `gorm:"type:text;not null"`
	// SeenAt is set when the user opens Wrapped from the banner; the banner is
	// hidden afterwards while Wrapped stays reachable from settings.
	SeenAt *time.Time
}
