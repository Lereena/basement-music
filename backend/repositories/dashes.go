package repositories

import "regexp"

// SplitSymbols matches every dash variant used to separate artist and title in
// track filenames.
const SplitSymbols = `[-−‐‑‒–—―]`

var dashRegexp = regexp.MustCompile(SplitSymbols)

// CanonicalizeDashes folds every dash variant to a plain hyphen so filenames
// that differ only by dash character (e.g. "Artist - Song" vs "Artist — Song")
// collapse to the same canonical form. Used to dedup tracks by song identity.
func CanonicalizeDashes(s string) string {
	return dashRegexp.ReplaceAllString(s, "-")
}
