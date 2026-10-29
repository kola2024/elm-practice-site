package main

import "core:encoding/json"
import "core:fmt"
import "core:net"
import "core:os"
import "core:path/filepath"
import "core:path/slashpath"
import "core:strconv"
import "core:strings"
import "core:time"
import "core:time/datetime"
import http "odin-http"

/* assumptions:
free_all() is called by odin-http
file serving is secure enough to not leak everything
*/

//


//this is all read only data, and seat availability needs to be done on the fly instead (array matching layout data len)
Cinema :: struct {
    next_id: Next_Id,
    showings: [dynamic]Showing,
	screens:  [dynamic]Screen,
    layouts:  [dynamic]Layout,
	movies:   [dynamic]Movie,
}
Next_Id :: struct {
    screen: int,
    movie: int,
    showing: int,
    layout: int,
}
Showing :: struct {
    id: int,
    screen_id: int,
    movie_id: int,
	time:     i64,
	flags:    [dynamic]string, //3d, blind friendly, etc
}
Screen :: struct {
	id: int,
	layout_id: int,
}
Layout :: struct {
    id: int,
    data: [dynamic]string,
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

cinema: Cinema

main :: proc() {
	json_bytes, ok := os.read_entire_file_from_path("cinema.json", context.temp_allocator) // temp alloc is never freed: whatever!
	if ok != nil {
		fmt.println("unable to load json")
		os.exit(1)
	}

	ok2 := json.unmarshal(json_bytes, &cinema)
	if ok2 != nil {
		fmt.println("unable to unmarshal json")
		os.exit(1)
	}

	router: http.Router
	http.router_init(&router)
	defer http.router_destroy(&router)

	// http.route_get(&router, "/movie/(%d+)", http.handler(get_movie)) //movie
	// http.route_get(&router, "/showing/(%d+)", http.handler(get_showings)) //showingS, movieS?
	// http.route_get(&router, "/screen/(%d+)", http.handler(get_screen)) //screen
	http.route_get(&router, "/all", http.handler(get_all)) //all


	//other requests serve files from the current folder , for now unnecessary
	http.route_get(&router, "(.*)", http.handler(serve_files)) // <- works better maybe than below
	//http.route_all(&router, "(.*)", http.handler(serve_files))

	server: http.Server
	http.server_shutdown_on_interrupt(&server)

	fmt.println("Listening on http://localhost:3000")
	err := http.listen_and_serve(
		&server,
		http.router_handler(&router),
		net.Endpoint{address = net.IP4_Loopback, port = 3000},
	)
	fmt.assertf(err == nil, "server error: %v", err)
}

get_all :: proc(req: ^http.Request, res: ^http.Response) {
	err := http.respond_json(res, cinema)
	if err != nil {fmt.eprintln("json marshal err:", err)
		http.respond(res, http.Status.Not_Found)
	} else do return
}
//just use all for now
// get_movie :: proc(req: ^http.Request, res: ^http.Response) {
// 	id, ok := strconv.parse_int(req.url_params[0]); if !ok {
// 		http.respond(res, http.Status.Bad_Request)
// 		return
// 	}
// 	for movie in cinema.movies {
// 		if movie.id == id {
// 			err := http.respond_json(res, movie)
// 			if err != nil do fmt.eprintln("json marshal err:", err)
// 			return
// 		}
// 	}
// 	http.respond(res, http.Status.Not_Found)
// 	return
// }
// get_showings :: proc(req: ^http.Request, res: ^http.Response) {
// 	id, ok := strconv.parse_int(req.url_params[0]); if !ok {
// 		http.respond(res, http.Status.Bad_Request)
// 		return
// 	}
// 	for screen in cinema.screens {
// 		if screen.id == id {
// 			err := http.respond_json(res, screen.showings)
// 			if err != nil do fmt.eprintln("json marshal err:", err)
// 			return
// 		}
// 	}
// 	http.respond(res, http.Status.Not_Found)
// 	return
// }
// get_screen :: proc(req: ^http.Request, res: ^http.Response) {
// 	id, ok := strconv.parse_int(req.url_params[0]); if !ok {
// 		http.respond(res, http.Status.Bad_Request)
// 		return
// 	}
// 	for screen in cinema.screens {
// 		if screen.id == id {
// 			err := http.respond_json(res, screen)
// 			if err != nil do fmt.eprintln("json marshal err:", err)
// 			return
// 		}
// 	}
// 	http.respond(res, http.Status.Not_Found)
// 	return
// }


//@PROD - potentially dangerous. maybe run from vscode container ?
serve_files :: proc(req: ^http.Request, res: ^http.Response) {
	path := req.url_params[0]

	//characters that may mean something to windows
	if strings.contains_any(path, "\\:\x00") {
		http.respond(res, http.Status.Not_Found)
		return
	}

	clean := slashpath.clean(path, context.temp_allocator)
	if !strings.has_prefix(clean, "/") {
		http.respond(res, http.Status.Not_Found)
		return
	}
	if clean == "/" do clean = "/index.html"

	file_path, jerr := filepath.join([]string{"frontend", clean[1:]}, context.temp_allocator)
	if jerr != nil {
		http.respond(res, http.Status.Not_Found)
		return
	}

	//verify the resolved path is still inside frontend
	root_abs, e1 := filepath.abs("frontend", context.temp_allocator)
	full_abs, e2 := filepath.abs(file_path, context.temp_allocator)
	inside :=
		strings.has_prefix(full_abs, root_abs) &&
		len(full_abs) > len(root_abs) &&
		(full_abs[len(root_abs)] == '\\' || full_abs[len(root_abs)] == '/')
	if !inside {
		http.respond(res, http.Status.Not_Found)
		return
	}

	http.respond_file(res, file_path)
}
