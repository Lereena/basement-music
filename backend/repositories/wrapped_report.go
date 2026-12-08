package repositories

import (
	"math"
	"sort"
	"time"
)

// Wrapped report computation. Pure functions over listen rows so it can be
// unit-tested without a database; WrappedRepository loads the rows and
// persists the results.

const (
	wrappedTopN = 5
	// Hidden gem candidates are drawn from the user's most-played tracks.
	wrappedGemCandidates = 25
	// A hidden gem must have been played at least this many times, so a
	// single accidental play doesn't qualify.
	wrappedGemMinPlays = 2
)

type wrappedListen struct {
	UserID     uint
	TrackID    string
	DurationMs int64
	StartedAt  time.Time
}

type wrappedTrackInfo struct {
	ID        string
	Title     string
	Artist    string
	Cover     string
	Duration  int
	UpdatedAt time.Time
	ArtistIDs []string
}

type wrappedArtistInfo struct {
	ID        string
	Name      string
	Image     string
	UpdatedAt time.Time
}

type wrappedTrack struct {
	ID        string `json:"id"`
	Title     string `json:"title"`
	Artist    string `json:"artist"`
	Cover     string `json:"cover"`
	Duration  int    `json:"duration"`
	UpdatedAt string `json:"updated_at"`
	Plays     int    `json:"plays"`
	Minutes   int    `json:"minutes"`
}

type wrappedArtist struct {
	ID        string        `json:"id"`
	Name      string        `json:"name"`
	Image     string        `json:"image"`
	UpdatedAt string        `json:"updated_at"`
	Plays     int           `json:"plays"`
	Minutes   int           `json:"minutes"`
	TopTrack  *wrappedTrack `json:"top_track"`
}

type wrappedMoment struct {
	Track *wrappedTrack `json:"track"`
	At    time.Time     `json:"at"`
	Plays int           `json:"plays,omitempty"`
}

type wrappedDay struct {
	Date    string `json:"date"` // YYYY-MM-DD, UTC
	Minutes int    `json:"minutes"`
	Listens int    `json:"listens"`
}

type wrappedHiddenGem struct {
	Track          *wrappedTrack `json:"track"`
	OtherListeners int           `json:"other_listeners"`
}

type wrappedCommunity struct {
	Listeners  int `json:"listeners"`
	Rank       int `json:"rank"`
	TopPercent int `json:"top_percent"`
	AvgMinutes int `json:"avg_minutes"`
	// Share of listeners (excluding the user) the user out-listened, 0–100.
	BeatPercent  int               `json:"beat_percent"`
	TopArtist    *wrappedArtist    `json:"top_artist"`
	TopTrack     *wrappedTrack     `json:"top_track"`
	HiddenGem    *wrappedHiddenGem `json:"hidden_gem"`
	TasteMatch   *int              `json:"taste_match"`
	TopArtistFan int               `json:"top_artist_fans"` // other listeners of the user's #1 artist
}

type wrappedReportData struct {
	Year            int             `json:"year"`
	GeneratedAt     time.Time       `json:"generated_at"`
	TotalMinutes    int             `json:"total_minutes"`
	Listens         int             `json:"listens"`
	DistinctTracks  int             `json:"distinct_tracks"`
	DistinctArtists int             `json:"distinct_artists"`
	LibraryTracks   int             `json:"library_tracks"`
	ActiveDays      int             `json:"active_days"`
	LongestStreak   int             `json:"longest_streak"`
	FavouritesAdded int             `json:"favourites_added"`
	TopTracks       []wrappedTrack  `json:"top_tracks"`
	TopArtists      []wrappedArtist `json:"top_artists"`
	FirstListen     *wrappedMoment  `json:"first_listen"`
	OnRepeat        *wrappedMoment  `json:"on_repeat"`
	BiggestDay      *wrappedDay     `json:"biggest_day"`
	Monthly         [12]int         `json:"monthly_minutes"`
	// Minutes per hour of week in UTC, index = weekday*24 + hour where
	// weekday 0 is Monday. Clients rotate it into their local timezone.
	HourOfWeekUTC [168]int         `json:"hour_of_week_utc"`
	Community     wrappedCommunity `json:"community"`
}

type wrappedInput struct {
	Year            int
	GeneratedAt     time.Time
	Listens         []wrappedListen
	Tracks          map[string]wrappedTrackInfo
	Artists         map[string]wrappedArtistInfo
	LibraryTracks   int
	FavouritesAdded map[uint]int
}

type trackAgg struct {
	plays int
	ms    int64
}

type userAgg struct {
	totalMs   int64
	listens   int
	tracks    map[string]*trackAgg
	artistsMs map[string]int64
	artistsN  map[string]int
	days      map[string]*wrappedDay
	dayMs     map[string]int64
	dayTrack  map[string]map[string]int // date → track → plays
	monthlyMs [12]int64
	hourMs    [168]int64
	first     *wrappedListen
}

// buildWrappedReports computes one report per user with listens in the input.
func buildWrappedReports(in wrappedInput) map[uint]*wrappedReportData {
	users := map[uint]*userAgg{}
	communityArtistMs := map[string]int64{}
	communityTrackMs := map[string]int64{}
	trackListeners := map[string]map[uint]bool{}
	artistListeners := map[string]map[uint]bool{}

	for i := range in.Listens {
		l := in.Listens[i]
		track, ok := in.Tracks[l.TrackID]
		if !ok {
			continue
		}
		u := users[l.UserID]
		if u == nil {
			u = &userAgg{
				tracks:    map[string]*trackAgg{},
				artistsMs: map[string]int64{},
				artistsN:  map[string]int{},
				days:      map[string]*wrappedDay{},
				dayMs:     map[string]int64{},
				dayTrack:  map[string]map[string]int{},
			}
			users[l.UserID] = u
		}
		at := l.StartedAt.UTC()
		u.totalMs += l.DurationMs
		u.listens++

		ta := u.tracks[l.TrackID]
		if ta == nil {
			ta = &trackAgg{}
			u.tracks[l.TrackID] = ta
		}
		ta.plays++
		ta.ms += l.DurationMs

		for _, artistID := range track.ArtistIDs {
			u.artistsMs[artistID] += l.DurationMs
			u.artistsN[artistID]++
			communityArtistMs[artistID] += l.DurationMs
			if artistListeners[artistID] == nil {
				artistListeners[artistID] = map[uint]bool{}
			}
			artistListeners[artistID][l.UserID] = true
		}
		communityTrackMs[l.TrackID] += l.DurationMs
		if trackListeners[l.TrackID] == nil {
			trackListeners[l.TrackID] = map[uint]bool{}
		}
		trackListeners[l.TrackID][l.UserID] = true

		date := at.Format("2006-01-02")
		day := u.days[date]
		if day == nil {
			day = &wrappedDay{Date: date}
			u.days[date] = day
			u.dayTrack[date] = map[string]int{}
		}
		day.Listens++
		u.dayMs[date] += l.DurationMs
		u.dayTrack[date][l.TrackID]++

		u.monthlyMs[at.Month()-1] += l.DurationMs
		weekday := (int(at.Weekday()) + 6) % 7 // Monday = 0
		u.hourMs[weekday*24+at.Hour()] += l.DurationMs

		if u.first == nil || at.Before(u.first.StartedAt) {
			u.first = &in.Listens[i]
		}
	}

	if len(users) == 0 {
		return map[uint]*wrappedReportData{}
	}

	// Community ranking by total listening time.
	userIDs := make([]uint, 0, len(users))
	var communityMs int64
	for id, u := range users {
		userIDs = append(userIDs, id)
		communityMs += u.totalMs
	}
	sort.Slice(userIDs, func(i, j int) bool {
		a, b := users[userIDs[i]], users[userIDs[j]]
		if a.totalMs != b.totalMs {
			return a.totalMs > b.totalMs
		}
		return userIDs[i] < userIDs[j]
	})
	listeners := len(userIDs)
	avgMinutes := msToMinutes(communityMs / int64(listeners))

	communityTopArtistID := topKey(communityArtistMs)
	communityTopTrackID := topKey(communityTrackMs)

	makeTrack := func(id string, agg *trackAgg) *wrappedTrack {
		info := in.Tracks[id]
		t := &wrappedTrack{
			ID:        info.ID,
			Title:     info.Title,
			Artist:    info.Artist,
			Cover:     info.Cover,
			Duration:  info.Duration,
			UpdatedAt: formatTime(info.UpdatedAt),
		}
		if agg != nil {
			t.Plays = agg.plays
			t.Minutes = msToMinutes(agg.ms)
		}
		return t
	}

	reports := make(map[uint]*wrappedReportData, len(users))
	for rankIdx, userID := range userIDs {
		u := users[userID]
		r := &wrappedReportData{
			Year:            in.Year,
			GeneratedAt:     in.GeneratedAt,
			TotalMinutes:    msToMinutes(u.totalMs),
			Listens:         u.listens,
			DistinctTracks:  len(u.tracks),
			DistinctArtists: len(u.artistsMs),
			LibraryTracks:   in.LibraryTracks,
			ActiveDays:      len(u.days),
			LongestStreak:   longestStreak(u.days),
			FavouritesAdded: in.FavouritesAdded[userID],
		}

		// Top tracks: by plays, then listening time.
		trackIDs := sortedTrackIDs(u.tracks)
		for _, id := range trackIDs[:min(wrappedTopN, len(trackIDs))] {
			r.TopTracks = append(r.TopTracks, *makeTrack(id, u.tracks[id]))
		}

		// Top artists: by listening time, then plays.
		artistIDs := make([]string, 0, len(u.artistsMs))
		for id := range u.artistsMs {
			artistIDs = append(artistIDs, id)
		}
		sort.Slice(artistIDs, func(i, j int) bool {
			a, b := artistIDs[i], artistIDs[j]
			if u.artistsMs[a] != u.artistsMs[b] {
				return u.artistsMs[a] > u.artistsMs[b]
			}
			if u.artistsN[a] != u.artistsN[b] {
				return u.artistsN[a] > u.artistsN[b]
			}
			return in.Artists[a].Name < in.Artists[b].Name
		})
		for _, id := range artistIDs[:min(wrappedTopN, len(artistIDs))] {
			artist := makeArtist(in.Artists[id], u.artistsN[id], u.artistsMs[id])
			// The artist's track this user played the most, to play on screen.
			for _, trackID := range trackIDs {
				if containsString(in.Tracks[trackID].ArtistIDs, id) {
					artist.TopTrack = makeTrack(trackID, u.tracks[trackID])
					break
				}
			}
			r.TopArtists = append(r.TopArtists, artist)
		}

		if u.first != nil {
			r.FirstListen = &wrappedMoment{Track: makeTrack(u.first.TrackID, u.tracks[u.first.TrackID]), At: u.first.StartedAt.UTC()}
		}

		// Biggest day and the most-repeated track within a single day.
		var bestDate string
		var repeatDate, repeatTrack string
		repeatPlays := 0
		dates := make([]string, 0, len(u.days))
		for d := range u.days {
			dates = append(dates, d)
		}
		sort.Strings(dates)
		for _, d := range dates {
			if bestDate == "" || u.dayMs[d] > u.dayMs[bestDate] {
				bestDate = d
			}
			dayTracks := make([]string, 0, len(u.dayTrack[d]))
			for trackID := range u.dayTrack[d] {
				dayTracks = append(dayTracks, trackID)
			}
			sort.Strings(dayTracks)
			for _, trackID := range dayTracks {
				if plays := u.dayTrack[d][trackID]; plays > repeatPlays {
					repeatPlays, repeatDate, repeatTrack = plays, d, trackID
				}
			}
		}
		if bestDate != "" {
			day := *u.days[bestDate]
			day.Minutes = msToMinutes(u.dayMs[bestDate])
			r.BiggestDay = &day
		}
		if repeatPlays >= 2 {
			at, _ := time.Parse("2006-01-02", repeatDate)
			r.OnRepeat = &wrappedMoment{Track: makeTrack(repeatTrack, u.tracks[repeatTrack]), At: at, Plays: repeatPlays}
		}

		for i, ms := range u.monthlyMs {
			r.Monthly[i] = msToMinutes(ms)
		}
		for i, ms := range u.hourMs {
			r.HourOfWeekUTC[i] = msToMinutes(ms)
		}

		// Community comparison.
		rank := rankIdx + 1
		c := wrappedCommunity{
			Listeners:  listeners,
			Rank:       rank,
			TopPercent: int(math.Ceil(float64(rank) / float64(listeners) * 100)),
			AvgMinutes: avgMinutes,
		}
		if listeners > 1 {
			c.BeatPercent = (listeners - rank) * 100 / (listeners - 1)
		} else {
			c.BeatPercent = 100
		}
		if communityTopArtistID != "" {
			a := makeArtist(in.Artists[communityTopArtistID], 0, communityArtistMs[communityTopArtistID])
			c.TopArtist = &a
		}
		if communityTopTrackID != "" {
			t := makeTrack(communityTopTrackID, nil)
			t.Minutes = msToMinutes(communityTrackMs[communityTopTrackID])
			c.TopTrack = t
		}
		if len(artistIDs) > 0 {
			c.TopArtistFan = len(artistListeners[artistIDs[0]]) - 1
		}

		// Hidden gem: among the user's most-played tracks, the one the fewest
		// other people listened to.
		bestOthers := -1
		for _, id := range trackIDs[:min(wrappedGemCandidates, len(trackIDs))] {
			if u.tracks[id].plays < wrappedGemMinPlays {
				continue
			}
			others := len(trackListeners[id]) - 1
			if bestOthers == -1 || others < bestOthers {
				bestOthers = others
				c.HiddenGem = &wrappedHiddenGem{Track: makeTrack(id, u.tracks[id]), OtherListeners: others}
			}
		}

		// Taste match: cosine similarity of the user's artist listening time
		// against everyone else's combined.
		if listeners > 1 {
			others := map[string]int64{}
			for id, ms := range communityArtistMs {
				others[id] = ms - u.artistsMs[id]
			}
			match := int(math.Round(cosine(u.artistsMs, others) * 100))
			c.TasteMatch = &match
		}

		r.Community = c
		reports[userID] = r
	}

	return reports
}

func makeArtist(info wrappedArtistInfo, plays int, ms int64) wrappedArtist {
	return wrappedArtist{
		ID:        info.ID,
		Name:      info.Name,
		Image:     info.Image,
		UpdatedAt: formatTime(info.UpdatedAt),
		Plays:     plays,
		Minutes:   msToMinutes(ms),
	}
}

func sortedTrackIDs(tracks map[string]*trackAgg) []string {
	ids := make([]string, 0, len(tracks))
	for id := range tracks {
		ids = append(ids, id)
	}
	sort.Slice(ids, func(i, j int) bool {
		a, b := tracks[ids[i]], tracks[ids[j]]
		if a.plays != b.plays {
			return a.plays > b.plays
		}
		if a.ms != b.ms {
			return a.ms > b.ms
		}
		return ids[i] < ids[j]
	})
	return ids
}

func longestStreak(days map[string]*wrappedDay) int {
	dates := make([]time.Time, 0, len(days))
	for d := range days {
		t, err := time.Parse("2006-01-02", d)
		if err == nil {
			dates = append(dates, t)
		}
	}
	sort.Slice(dates, func(i, j int) bool { return dates[i].Before(dates[j]) })
	best, current := 0, 0
	for i, d := range dates {
		if i > 0 && d.Sub(dates[i-1]) == 24*time.Hour {
			current++
		} else {
			current = 1
		}
		best = max(best, current)
	}
	return best
}

func topKey(m map[string]int64) string {
	best := ""
	for k, v := range m {
		if best == "" || v > m[best] || (v == m[best] && k < best) {
			best = k
		}
	}
	return best
}

func cosine(a, b map[string]int64) float64 {
	var dot, na, nb float64
	for k, v := range a {
		dot += float64(v) * float64(b[k])
		na += float64(v) * float64(v)
	}
	for _, v := range b {
		nb += float64(v) * float64(v)
	}
	if na == 0 || nb == 0 {
		return 0
	}
	return dot / (math.Sqrt(na) * math.Sqrt(nb))
}

func msToMinutes(ms int64) int { return int(math.Round(float64(ms) / 60000)) }

func formatTime(t time.Time) string {
	if t.IsZero() {
		return ""
	}
	return t.UTC().Format(time.RFC3339Nano)
}

func containsString(list []string, s string) bool {
	for _, v := range list {
		if v == s {
			return true
		}
	}
	return false
}
