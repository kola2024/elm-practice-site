module Decoders exposing (..)

import Json.Decode as D
import Types exposing (..)
import Time


posixDecoder : D.Decoder Time.Posix
posixDecoder =
    D.int
        |> D.map (\seconds -> Time.millisToPosix (seconds * 1000))


nextIdDecoder : D.Decoder NextId
nextIdDecoder =
    D.map4 NextId
        (D.field "screen" D.int)
        (D.field "movie" D.int)
        (D.field "showing" D.int)
        (D.field "layout" D.int)


showingDecoder : D.Decoder Showing
showingDecoder =
    D.map5 Showing
        (D.field "id" D.int)
        (D.field "screen_id" D.int)
        (D.field "movie_id" D.int)
        (D.field "time" posixDecoder)
        (D.field "flags" (D.list D.string))


screenDecoder : D.Decoder Screen
screenDecoder =
    D.map2 Screen
        (D.field "id" D.int)
        (D.field "layout_id" D.int)


layoutDecoder : D.Decoder Layout
layoutDecoder =
    D.map2 Layout
        (D.field "id" D.int)
        (D.field "data" (D.list D.string))


movieDecoder : D.Decoder Movie
movieDecoder =
    D.map8 Movie
        (D.field "id" D.int)
        (D.field "title" D.string)
        (D.field "minutes" D.int)
        (D.field "release_year" D.int)
        (D.field "description" D.string)
        (D.field "age_rating" D.string)
        (D.field "image_link" D.string)
        (D.field "trailer_link" D.string)


cinemaDecoder : D.Decoder Cinema
cinemaDecoder =
    D.map5 Cinema
        (D.field "next_id" nextIdDecoder)
        (D.field "showings" (D.list showingDecoder))
        (D.field "screens" (D.list screenDecoder))
        (D.field "layouts" (D.list layoutDecoder))
        (D.field "movies" (D.list movieDecoder))
