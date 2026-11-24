package main

import "core:crypto/_subtle"
import "core:encoding/json"
import "core:fmt"
import "core:math"
import "core:math/rand"
import "core:net"
import "core:os"
import "core:path/filepath"
import "core:path/slashpath"
import "core:strconv"
import "core:strings"
import "core:time"
import http "odin-http"

/* assumptions:
file serving is secure enough to not leak everything
http lib calls freeall

in env: FORNTEND_ROOT
*/

PORT :: 3001
//this is all read only data, and seat availability needs to be done on the fly instead (array matching layout data len)
Cinema :: struct {
	next_id:  Next_Id,
	showings: [dynamic]Showing,
	screens:  [dynamic]Screen,
	movies:   [dynamic]Movie,
}
Next_Id :: struct {
	screen:  int,
	movie:   int,
	showing: int,
}
Showing :: struct {
	id:        int,
	screen_id: int,
	movie_id:  int,
	time:      i64,
	flag:      string, //3d, blind friendly, etc
}
Screen :: struct {
	id:     int,
	layout: string,
}

Movie :: struct {
	id:           int,
	title:        string,
	minutes:      int,
	release_year: int,
	description:  string,
	age_rating:   string,
	image_link:   string,
	trailer_link: string,
}

//--

TempAvailability :: struct {
	showing_id:  int,
	unavailable: [dynamic]SeatId,
}

SeatId :: struct {
	row:    rune,
	column: int,
}

PaymentData :: struct {
	tickets: [dynamic]Ticket,
}

Ticket :: struct {
	id:      int,
	text:    string,
	subtext: string,
	price:   int,
}

cinema: Cinema
payment_data: PaymentData

CINEMA_JSON_DIR :: "../cinema.json"
TICKETS_JSON_DIR :: "../tickets.json"

main :: proc() {
	json_bytes, rerr := os.read_entire_file_from_path(CINEMA_JSON_DIR, context.temp_allocator)
	if rerr != nil {
		fmt.println("unable to load json")
		os.exit(1)
	}

	if err := json.unmarshal(json_bytes, &cinema); err != nil {
		fmt.println("unable to unmarshal json")
		os.exit(1)
	}

	filebytes, rerr2 := os.read_entire_file_from_path(TICKETS_JSON_DIR, context.temp_allocator)
	if rerr2 != nil {
		fmt.println("unable to load tickets json")
		os.exit(1)
	}

	if err := json.unmarshal(filebytes, &payment_data); err != nil {
		fmt.println("unable to unmarshal ticket json")
		os.exit(1)
	}

	assert(len(payment_data.tickets) < 10, "tickets cannot be more than 10")


	router: http.Router
	http.router_init(&router)
	defer http.router_destroy(&router)

	http.route_get(&router, "/all", http.handler(get_all)) //all
	http.route_get(&router, "/availability/(%d+)", http.handler(get_avail))
	http.route_get(&router, "/paymentdata", http.handler(get_payment_data))
	http.route_get(&router, "/paymentConfirm/(%d+)/(%d+)", http.handler(get_payment_confirm))

	//other requests serve files from the current folder , for now unnecessary
	http.route_get(&router, "(.*)", http.handler(serve_files)) // <- works better maybe than below
	//http.route_all(&router, "(.*)", http.handler(serve_files))

	server: http.Server
	http.server_shutdown_on_interrupt(&server)

	fmt.printfln("Listening on http://localhost:%i", PORT)
	err := http.listen_and_serve(
		&server,
		http.router_handler(&router),
		net.Endpoint{address = net.IP4_Loopback, port = PORT},
	)
	fmt.assertf(err == nil, "server error: %v", err)
}

get_all :: proc(req: ^http.Request, res: ^http.Response) {
	err := http.respond_json(res, cinema)
	if err != nil {fmt.eprintln("json marshal err:", err)
		http.respond(res, http.Status.Internal_Server_Error)
	} else do return
}

get_avail :: proc(req: ^http.Request, res: ^http.Response) {
	id, ok := strconv.parse_int(req.url_params[0])
	if !ok {
		http.respond(res, http.Status.Bad_Request)
		return
	}
	for showing in cinema.showings {
		if showing.id == id {
			a := make_avail(showing)
			err := http.respond_json(res, a)
			if err != nil do fmt.eprintln("json merr:", err)
			return
		}
	}
	http.respond(res, http.Status.Not_Found)
	return
}

make_avail :: proc(showing: Showing) -> TempAvailability {
	for screen in cinema.screens {
		if screen.id == showing.screen_id {
			a := TempAvailability {
				showing_id  = showing.id,
				unavailable = make([dynamic]SeatId, context.temp_allocator),
			}
			//calc len of row
			row_len: int
			for char, idx in screen.layout {
				if char == '/' {
					row_len = idx + 1
					break
				}
			}
			//rest
			current_row: int = 1
			for char, idx in screen.layout {
				if char == '/' {
					current_row += 1
					continue
				}

				col_idx := idx - (row_len * (current_row - 1)) + 1
				if char != '|' && char != 'W' {
					append(&a.unavailable, {row = rune(current_row + 64), column = col_idx})
				} else if rand.int_range(0, 10) > 8 {
					append(&a.unavailable, {row = rune(current_row + 64), column = col_idx})
				}


			}
			return a
		}

	}
	return TempAvailability{}
}

get_payment_data :: proc(req: ^http.Request, res: ^http.Response) {
	err := http.respond_json(res, payment_data)
	if err != nil do fmt.eprintln("json merr:", err)
}

get_payment_confirm :: proc(req: ^http.Request, res: ^http.Response) {
	total_cost, ok := strconv.parse_int(req.url_params[0])
	if !ok {
		http.respond(res, http.Status.Bad_Request)
		return
	}
	tickets_as_string := (req.url_params[1])

	tickets : [dynamic]Ticket
	max_ticket_id := len(payment_data.tickets)

	for char in tickets_as_string {
		digit, ok := strconv.digit_to_int(char)
		if !ok || digit > max_ticket_id {
			http.respond(res, http.Status.Bad_Request)
			return
		}
		
		for t in payment_data.tickets {
			if t.id == digit {
				append(&tickets, t)
				break
			}
		}
	}

	sum : int
	for t in tickets {
		sum += t.price
	}
	if sum == total_cost {
		err := http.respond_json(res, true)
		if err != nil {
			http.respond(res, http.Status.Internal_Server_Error)
			fmt.eprintln("json err:", err)
		}
		return
	}
	else {
		err := http.respond_json(res, false)
		if err != nil {
			http.respond(res, http.Status.Internal_Server_Error)
			fmt.eprintln("json err:", err)
		}
		return
	}
	http.respond(res, http.Status.Internal_Server_Error)


}

is_inside :: proc(root, path: string) -> bool {
	if len(path) <= len(root) || !strings.has_prefix(path, root) do return false
	i := path[len(root)]
	return i == '/' || i == '\\'
}

is_file :: proc(path: string) -> bool {
	return os.exists(path) && !os.is_dir(path)
}


// i am now 99% confident arbritary file access is not possible. extensive testing has shut down escape chars and whatnot.
// a whitelist may ensure 100% safety
serve_files :: proc(req: ^http.Request, res: ^http.Response) {
	raw := req.url_params[0]

	//illegal chars
	if strings.contains_any(raw, "\\:\x00") {
		http.respond(res, http.Status.Bad_Request)
		return
	}

	clean := slashpath.clean(raw, context.temp_allocator)
	if !strings.has_prefix(clean, "/") {
		http.respond(res, http.Status.Bad_Request)
		return
	}
	//if clean == "/" do clean = "/index.html"
	rel := "index.html" if clean == "/" else clean[1:]

	final, jerr := filepath.join([]string{FRONTEND_ROOT, rel}, context.temp_allocator)
	if jerr != nil {
		http.respond(res, http.Status.Internal_Server_Error)
		return
	}

	//double check
	if !is_inside(FRONTEND_ROOT, final) {
		http.respond(res, http.Status.Forbidden)
		return
	}

	if is_file(final) {
		http.respond_file(res, final)
		return
	}

	if slashpath.ext(clean) != "" {
		http.respond(res, http.Status.Not_Found)
		return
	}

	//allow internal linking
	index, _ := filepath.join({FRONTEND_ROOT, "index.html"}, context.temp_allocator)
	http.respond_file(res, index)
}


log1 :: proc(args: ..any, sep := " ") {
	fmt.println(args, sep)
}
