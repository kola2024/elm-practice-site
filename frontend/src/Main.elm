module Main exposing (main)

import Browser
import Browser.Navigation as Nav
import Calender as C
import Decoders as D
import Html exposing (..)
import Html.Attributes as Attr
import Html.Events
import Http
import Json.Decode exposing (bool)
import Time
import Types exposing (..)
import Url exposing (Protocol(..))
import Url.Parser as Parser exposing ((</>))
import Utils as U



-- MAIN


main : Program () Model Msg
main =
    Browser.application
        { init = init
        , view = view
        , update = update
        , subscriptions = \_ -> Sub.none
        , onUrlRequest = LinkClicked
        , onUrlChange = UrlChanged
        }



-- ROUTING


type Route
    = Home
    | Showing Int
    | Unknown


routeParser : Parser.Parser (Route -> a) a
routeParser =
    Parser.oneOf
        [ Parser.map Home Parser.top
        , Parser.map Showing (Parser.s "showing" </> Parser.int)
        ]


toRoute : Url.Url -> Route
toRoute url =
    Maybe.withDefault Unknown (Parser.parse routeParser url)



-- MODEL


type alias Model =
    { key : Nav.Key
    , route : Route
    , localDate : Date
    , cinema : Remote Cinema
    , availability : List Availability
    }


init : () -> Url.Url -> Nav.Key -> ( Model, Cmd Msg )
init _ url key =
    ( { key = key, route = toRoute url, localDate = ( 2026, 1, 1 ), cinema = Loading, availability = [] }
      --time: 1/1/26 00:00
    , fetchCinema
    )


fetchCinema : Cmd Msg
fetchCinema =
    Http.get
        { url = "/all"
        , expect = Http.expectJson GotCinema D.cinemaDecoder
        }



-- UPDATE


type Msg
    = LinkClicked Browser.UrlRequest
    | UrlChanged Url.Url
    | GotCinema (Result Http.Error Cinema)
    | Refetch
    | SeatSelected Availability Seat


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        LinkClicked request ->
            case request of
                Browser.Internal url ->
                    ( model, Nav.pushUrl model.key (Url.toString url) )

                Browser.External href ->
                    ( model, Nav.load href )

        UrlChanged url ->
            ( { model | route = toRoute url }, Cmd.none )

        GotCinema (Ok cinema) ->
            ( { model | cinema = Success cinema, availability = populateAvailability cinema }, Cmd.none )

        GotCinema (Err err) ->
            ( { model | cinema = Failure err }, Cmd.none )

        Refetch ->
            ( { model | cinema = Loading }, fetchCinema )

        SeatSelected avail seat ->
            ( { model | availability = reserveSeat model.availability avail seat }, Cmd.none )



-- signature: List Layout (size of cinema.showings)
-- for each showing in cinema.showings
-- map showing.screen_id -> screen
-- map screen.layout_id & screen.id -> layout{screen.layout_id, screen.(layout_id->layout).data}


-- signature: List List List Seat (List Availability) -> Seat
--  each avail needs scanned. Then each row in each avail can be checked for correct row_id of seat. Then each column can be checked


reserveSeat : List Availability -> Availability -> Seat -> List Availability
reserveSeat avails avail seat =
    List.map
        (\a ->
            if a == avail then
                reserve seat a

            else
                a
        )
        avails

reserve : Seat -> Availability -> Availability --uninifhsed while i think about it
reserve seat a =
    List.map (\s -> 
        if s == a.data then
            a.s
        else
            seat
        )
        seat

reserve2 : Seat -> List Row -> List Row
reserve2 seat lr =
    List.map2


concatHashThing : Int -> Char -> Int
concatHashThing i c =
    let
        b =
            Char.toCode c
    in
    (b * 10000) + i


populateAvailability : Cinema -> List Availability
populateAvailability cinema =
    List.filterMap (availabilityForShowing cinema) cinema.showings


availabilityForShowing : Cinema -> Showing -> Maybe Availability
availabilityForShowing cinema showing =
    U.findById showing.screen_id cinema.screens
        |> Maybe.andThen
            (\screen ->
                U.findById screen.layout_id cinema.layouts
                    |> Maybe.map (\layout -> makeAvailability screen.id layout.data)
            )


charsFromData : String -> List (List Char)
charsFromData data =
    List.map String.toList (String.split "/" data)


makeRow : Char -> List Char -> List Char -> Row
makeRow id l a =
    let
        i =
            List.range 1 (List.length l)
    in
    { id = id
    , seats = List.map3 (makeSeat id) i l a
    }


makeSeat : Char -> Int -> Char -> Char -> Seat
makeSeat row col kindChar availChar =
    let
        kind : SeatType
        kind =
            case kindChar of
                'W' ->
                    WheelchairSeat

                '|' ->
                    RegularSeat

                _ ->
                    NoSeat

        avail : SeatAvail
        avail =
            case availChar of
                'R' ->
                    Reserved

                'F' ->
                    Free

                _ ->
                    Unavailable
    in
    { row = row
    , column = col
    , kind = kind
    , avail = avail
    }


debugSetChar : Int -> Char -> String -> String
debugSetChar i c s =
    String.left i s ++ String.fromChar c ++ String.dropLeft (i + 1) s


makeAvailability : Int -> String -> Availability
makeAvailability screen_id layout =
    let
        avail =
            String.replace "W" "F" layout
                |> String.replace "|" "F"
                |> String.replace "." "U"
                |> debugSetChar 5 'R'

        rows_amount =
            String.split "/" avail

        i : List Char
        i =
            List.map Char.fromCode (List.range 65 (65 + List.length rows_amount))

        seats : List Row
        seats =
            List.map3 makeRow i (charsFromData layout) (charsFromData avail)
    in
    { screen_id = screen_id
    , data = seats
    }



--Maybe.andThen (\screen -> U.findById screen.layout_id cinema.layouts)) cinema.showings
-- VIEW


view : Model -> Browser.Document Msg
view model =
    { title = "elm+backend"
    , body =
        [ case model.cinema of
            Loading ->
                text "Loading..."

            Failure err ->
                text (U.httpErrorToString err)

            Success cinema ->
                viewSite model.route model cinema model.availability

        --<- a little messy? could do switch case here
        ]
    }


viewSite : Route -> Model -> Cinema -> List Availability -> Html Msg
viewSite route model cinema availability =
    case route of
        Home ->
            div [ Attr.class "movies" ]
                --messy. later if expanded on put in own viewMovie
                --unecessary div?
                [ div [ Attr.class "movie-cards" ] (List.map (viewMovieCard Time.utc model.localDate cinema) cinema.movies)
                , button [ Html.Events.onClick Refetch ] [ text "Reload" ]
                ]

        Showing id ->
            case
                List.map (makeLocalShowing Time.utc) cinema.showings
                    |> U.findById id
                    |> Maybe.andThen (makeShowingDetails cinema availability)
            of
                Nothing ->
                    h1 [] [ text "this page should not exist." ]

                Just details ->
                    viewShowing details

        Unknown ->
            h1 [] [ text "this page should not exist. href is WRONG." ]


makeShowingDetails : Cinema -> List Availability -> LocalShowing -> Maybe ShowingDetails
makeShowingDetails cinema availability sh =
    let
        screen =
            U.findById sh.screen_id cinema.screens

        layout =
            screen
                |> Maybe.andThen (\sc -> U.findById sc.layout_id cinema.layouts)
    in
    Maybe.map4 (ShowingDetails sh) screen layout (U.findById sh.movie_id cinema.movies) (U.findByScreenId sh.screen_id availability)



-- title title
-- layout desc
-- booking booking
--todo:


viewShowing : ShowingDetails -> Html Msg
viewShowing details =
    div [ Attr.class "seats-main" ]
        [ div [ Attr.class "seats-title" ]
            [ h1 [] [ text details.movie.title ]
            , p [] [ text ("Screen " ++ String.fromInt details.screen.id ++ " at " ++ C.formatTime details.showing.hour details.showing.minute) ]
            ]
        , viewLayout details.availability
        , div [ Attr.class "seats-info" ]
            [ div [ Attr.class "movie-sub-info" ]
                [ button [] [ text details.movie.age_rating ]
                , p [] [ text (String.fromInt details.movie.minutes ++ "m") ]
                ]
            , p [] [ text details.movie.description ]
            ]
        , div [ Attr.class "seats-confirmation" ]
            [ p [] [ text "X tickets: X adult and X child. Seats XY, XY, and XY." ]
            , button [] [ text "Confirm" ]
            ]

        --, viewLayout details.availability.data
        ]



-- string -> list char (rows) -\
--                               > list seats
-- string -> list char (rows) -/


viewLayout : Availability -> Html Msg
viewLayout avail =
    div [ Attr.class "layout" ]
        [ h1 [] []
        , div [ Attr.class "layout-sub" ]
            (List.map viewRow avail.data)
        ]


viewRow : Row -> Html Msg
viewRow row =
    div [ Attr.class "seat-row" ]
        (h3 [] [ text (String.fromChar row.id) ]
            :: List.map viewSeat row.seats
        )


viewSeat : Seat -> Html msg
viewSeat seat =
    case seat.avail of
        Reserved ->
            button [ Attr.class "reserved-seat" ] [ text (String.fromInt seat.column), viewSeatKind seat.kind ]

        Free ->
            button [ Attr.class "free-seat" ] [ text (String.fromInt seat.column), viewSeatKind seat.kind ]

        Unavailable ->
            button [ Attr.class "unavailable-seat" ] [ viewSeatKind seat.kind ]


viewSeatKind : SeatType -> Html msg
viewSeatKind avail =
    case avail of
        WheelchairSeat ->
            text "♿"

        RegularSeat ->
            text "💺"

        NoSeat ->
            text ""


{-| css plan:
movie card is split into 3 sections: top left, top right, and bottom
top left: image
top right: rating (button for now as placeholder graphic) and title
description directly under
bottom half: dedicated to showings
-}
viewMovieCard :
    Time.Zone
    -> Date
    -> Cinema
    -> Movie
    -> Html msg
viewMovieCard zone today cinema movie =
    div [ Attr.class "movie-card" ]
        [ div [ Attr.class "movie-image" ]
            [ img [ Attr.src movie.image_link ] [] ]
        , div [ Attr.class "movie-info" ]
            [ h2 [] [ text (movie.title ++ " (" ++ String.fromInt movie.release_year ++ ")") ]
            , div [ Attr.class "movie-sub-info" ]
                [ button [] [ text movie.age_rating ]
                , p [] [ text (String.fromInt movie.minutes ++ "m") ]
                ]
            , p [] [ text movie.description ]
            ]
        , viewMovieShowings zone today (List.filter (\s -> s.movie_id == movie.id) cinema.showings)

        --, a [ Attr.href movie.trailer_link ] [ text "trailer" ] --maybe not for simple start. prob img would be clickable for this anyway
        ]


makeLocalShowing : Time.Zone -> Showing -> LocalShowing
makeLocalShowing zone showing =
    { id = showing.id
    , movie_id = showing.movie_id
    , screen_id = showing.screen_id
    , date = C.dateFromPosix zone showing.time
    , hour = Time.toHour zone showing.time
    , minute = Time.toMinute zone showing.time
    , flag = showing.flag
    }


viewMovieShowings :
    Time.Zone
    -> Date
    -> List Showing
    -> Html msg
viewMovieShowings zone today movieShowings =
    let
        localShowings =
            List.map (makeLocalShowing zone) movieShowings
    in
    div [ Attr.class "movie-showings" ]
        (List.map (viewDay localShowings today) (U.unique (List.map .date localShowings)))


viewDay : List LocalShowing -> Date -> Date -> Html msg
viewDay showings today date =
    let
        dayShowings =
            List.filter (\s -> s.date == date) showings
    in
    div [ Attr.class "day" ]
        [ h3 []
            [ text
                (if date == today then
                    "Today"

                 else
                    C.formatDate date
                )
            ]
        , div [ Attr.class "flag-showings" ]
            (List.map (viewFlag dayShowings) (U.unique (List.map .flag dayShowings)))
        ]


viewFlag : List LocalShowing -> String -> Html msg
viewFlag dayShowings flag =
    let
        groupShowings =
            List.filter (\s -> s.flag == flag) dayShowings
    in
    div [ Attr.class "flag-group" ]
        [ h5 [] [ text flag ]
        , div [ Attr.class "showings" ] (List.map viewMovieShowing groupShowings)
        ]


viewMovieShowing : LocalShowing -> Html msg
viewMovieShowing showing =
    div [ Attr.class "showing" ]
        [ a [ Attr.class "button", Attr.class "showing-button", Attr.href ("/showing/" ++ String.fromInt showing.id) ]
            [ text
                (C.formatTime showing.hour showing.minute)
            ]
        ]
