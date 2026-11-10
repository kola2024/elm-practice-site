package main

import "core:encoding/json"
import "core:fmt"
import "core:net"
import "core:os"
import "core:path/filepath"
import "core:path/slashpath"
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
	flag:    string, //3d, blind friendly, etc
}
Screen :: struct {
	id: int,
	layout_id: int,
}
Layout :: struct {
    id: int,
    data: string,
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

CINEMA_JSON_DIR :: "../cinema.json"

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

	router: http.Router
	http.router_init(&router)
	defer http.router_destroy(&router)

	http.route_get(&router, "/all", http.handler(get_all)) //all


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

is_inside :: proc(root, path: string) -> bool {
	if len(path) <= len(root) || !strings.has_prefix(path, root) do return false
	i := path[len(root)]
	return i == '/' || i == '\\' 
}

is_file :: proc(path: string) -> bool {
	return os.exists(path) && !os.is_dir(path)
}


//@PROD - potentially dangerous. maybe run from container ?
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


log1 :: proc (args: ..any, sep := " ") {
	fmt.println(args, sep)
}


