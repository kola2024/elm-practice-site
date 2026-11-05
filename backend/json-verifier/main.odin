package json

import main "../"
import "core:encoding/json"
import "core:fmt"
import "core:os"
import "core:slice"
import "core:sort"
import "core:strconv"
import "core:strings"

CINEMA_JSON_DIR :: "../../cinema.json"

SCREEN_SHOWING_INTERVAL :: 15 //minutes

cinema: main.Cinema

Verifier :: struct {
	errors: int,
}

main :: proc() {
	json_bytes, ok := os.read_entire_file_from_path(CINEMA_JSON_DIR, context.temp_allocator)
	if ok != nil {
		fmt.println("unable to load json")
		os.exit(1)
	}

	ok2 := json.unmarshal(json_bytes, &cinema)
	if ok2 != nil {
		fmt.println("unable to unmarshal json")
		os.exit(1)
	}

	//to do: add ID checker (ensure)

	verifier: Verifier
	v := &verifier


	//next id - automated based on LARGEST id
	cinema.next_id.screen = largest_id_in_slice(
		cinema.screens[:],
		proc(e: main.Screen) -> int {return e.id},
	)+1
	cinema.next_id.movie = largest_id_in_slice(
		cinema.movies[:],
		proc(e: main.Movie) -> int {return e.id},
	)+1
	cinema.next_id.showing = largest_id_in_slice(
		cinema.showings[:],
		proc(e: main.Showing) -> int {return e.id},
	)+1
	cinema.next_id.layout = largest_id_in_slice(
		cinema.layouts[:],
		proc(e: main.Layout) -> int {return e.id},
	)+1

	largest_id_in_slice :: proc(s: []$T, id_accessor: proc(_: T) -> int) -> int {
		if len(s) == 0 {
			fmt.println("empty slice ??")
			os.exit(1)
		}
		largest: int = id_accessor(s[0])
		for e in s {
			if id_accessor(e) > largest do largest = id_accessor(e)
		}
		return largest
	}

	//sort showings (lazy alternative to a ui editor)
	slice.sort_by(cinema.showings[:], proc(a, b: main.Showing) -> bool {
		if a.screen_id != b.screen_id {
			return a.screen_id < b.screen_id
		}
		return a.time < b.time
	})

	marshal_data, marsherr := json.marshal(cinema)
	if marsherr != nil {
		fmt.println("unable to marshal json")
		os.exit(1)
	}
	wrerr := os.write_entire_file_from_bytes(CINEMA_JSON_DIR, marshal_data)
	if wrerr != nil {
		fmt.println("unable to write to file")
		os.exit(1)
	}

	//check times do not intersect, accounting for interval

	showing :: struct {
		start, end: i64,
		id:         int,
	}

	posix_to_hhmm :: proc(posix: i64) -> string {
		hh := (posix / 3600) % 24
		mm := (posix / 60) % 60
		t := fmt.aprint(hh, ":", mm, sep = "")
		return t
	}

	//could sort screen showings for user and this might also sort faster?
	for screen in cinema.screens {
		screen_showings: [dynamic]showing
		defer delete(screen_showings)
		for showing in cinema.showings {
			if showing.screen_id == screen.id { 	//for showings in screen, append start and end to screen showings, adding screen interval
				movie_minutes: int = 0
				for m in cinema.movies {
					if showing.movie_id == m.id {
						movie_minutes = m.minutes
						break
					}
				}
				if movie_minutes == 0 {
					fmt.println("fatal error: couldnt not find movie")
					os.exit(1)
				}
				append(
					&screen_showings,
					{
						showing.time,
						showing.time + secs(movie_minutes) + secs(SCREEN_SHOWING_INTERVAL),
						showing.id,
					},
				)
			}
		}
		for i in 0 ..< len(screen_showings) {
			for j in i + 1 ..< len(screen_showings) {
				a, b := screen_showings[i], screen_showings[j]
				if (a.start < b.end && b.start < a.end) {
					vprintln(
						v,
						"screen",
						screen.id,
						"has overlap on showing ids ( interval:",
						SCREEN_SHOWING_INTERVAL,
						"m ):\n   ",
						a.id,
						"(",
						posix_to_hhmm(a.start),
						posix_to_hhmm(a.end),
						")\n   ",
						b.id,
						"(",
						posix_to_hhmm(b.start),
						posix_to_hhmm(b.end),
						")",
					)
				}
			}
		}
	}


	if verifier.errors > 0 {
		fmt.println("json verifier failed with", verifier.errors, "errors")
		os.exit(1) //<--
	} else {
		fmt.println("json verifier succeeded")
		os.exit(0)
	}
}

secs :: proc(mins: int) -> i64 {
	return i64(mins) * 60
}

vprintln :: proc(v: ^Verifier, args: ..any, sep := " ") {
	fmt.println(args = args, sep = sep)
	v.errors += 1
}
