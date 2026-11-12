module Main exposing (main)

import Browser
import Browser.Navigation as Nav
import Calender as C
import Decoders as D
import Html exposing (..)
import Html.Attributes as Attr
import Html.Events
import Http
import Set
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
    | Showing Availability
    | Unknown


routeParser : Parser.Parser (Route -> a) a
routeParser =
    Parser.oneOf
        [ Parser.map Home Parser.top
        , Parser.map initShowing (Parser.s "showing" </> Parser.int)
        ]


toRoute : Url.Url -> Route
toRoute url =
    Maybe.withDefault Unknown (Parser.parse routeParser url)

--some initial data must be passed to the model (rn just a Maybe Availability for the one page that needs data but can do union later)
-- zerod data works fine but actual data: two options: http request from backend OR derive from cinema.showings
-- http is more realistic and practical and separation of psuedo mutable vs immutable would be good
-- derived is a blanket fix but it would be good enough for now (issue is seems to not be easy)


initShowing : List Showing -> Int -> Route -- maybe fetch is needed after all. cant really grab the showing list before it exists. kind of circular? but not really?
initShowing i =
    let
        showing = U.findById i 

    in
    Showing { showing_id = i, unavailable = Set.empty, selected = Set.empty } --dont make empty

-- MODEL


type alias Model =
    { key : Nav.Key
    , route : Route
    , localDate : Date
    , cinema : Remote Cinema
    , availability : Maybe Availability
    }


init : () -> Url.Url -> Nav.Key -> ( Model, Cmd Msg )
init _ url key =
    ( { key = key, route = toRoute url, localDate = { year = 2026, month = 1, day = 1 }, cinema = Loading, availability = Nothing }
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
    | LoadAvailability Availability



-- | SeatSelected Availability Seat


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
            ( { model | cinema = Success cinema }, Cmd.none )

        GotCinema (Err err) ->
            ( { model | cinema = Failure err }, Cmd.none )

        Refetch ->
            ( { model | cinema = Loading }, fetchCinema )

        LoadAvailability avail ->
            ( { model | availability = Just avail }, Cmd.none )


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
                viewSite model.route model cinema

        --<- a little messy? could do switch case here
        ]
    }


viewSite : Route -> Model -> Cinema -> Html Msg
viewSite route model cinema =
    case route of
        Home ->
            div [ Attr.class "movies" ]
                --messy. later if expanded on put in own viewMovie
                --unecessary div?
                [ div [ Attr.class "movie-cards" ] (List.map (viewMovieCard model.localDate cinema) cinema.movies)
                , button [ Html.Events.onClick Refetch ] [ text "Reload" ]
                ]

        Showing avail ->
            case
                cinema.showings
                    |> U.findById avail.showing_id
            of
                Nothing ->
                    h1 [] [ text "this page should not exist." ]

                Just showing ->
                    viewShowing showing cinema avail

        Unknown ->
            h1 [] [ text "this page should not exist. href is WRONG." ]


viewShowing : Showing -> Cinema -> Availability -> Html Msg
viewShowing showing cinema avail =
    let
        hhmm =
            C.timeFromPosix Time.utc showing.posix

        screen =
            case U.findById showing.screen_id cinema.screens of
                Just s ->
                    s

                Nothing ->
                    Debug.log "SCREEN NOT FOUND"
                        { layout = [], id = 0 }

        --@fallback
        movie =
            case U.findById showing.movie_id cinema.movies of
                Just m ->
                    m

                Nothing ->
                    Debug.log "MOVIE NOT FOUND"
                        { title = "", minutes = 0, release_year = 0, description = "", age_rating = "", image_link = "", trailer_link = "", id = 0 }

        --@fallback
    in
    div [ Attr.class "seats-main" ]
        [ div [ Attr.class "seats-title" ]
            [ h1 [] [ text movie.title ]
            , p [] [ text ("Screen " ++ String.fromInt screen.id ++ " at " ++ C.formatTime hhmm.hour hhmm.minute) ]
            ]
        , viewLayout avail screen.layout
        , div [ Attr.class "seats-info" ]
            [ div [ Attr.class "movie-sub-info" ]
                [ button [] [ text movie.age_rating ]
                , p [] [ text (String.fromInt movie.minutes ++ "m") ]
                ]
            , p [] [ text movie.description ]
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


viewLayout : Availability -> List Row -> Html Msg
viewLayout avail layout =
    div [ Attr.class "layout" ]
        [ h1 [] []
        , div [ Attr.class "layout-sub" ]
            (List.map (viewRow avail) layout)
        ]


viewRow : Availability -> Row -> Html Msg
viewRow avail row =
    div [ Attr.class "seat-row" ]
        (h3 [] [ text (String.fromChar row.id) ]
            :: List.map (viewSeat avail) row.seats
        )


viewSeat : Availability -> Seat -> Html msg
viewSeat avail seat =
    let
        isSelected =
            Set.member (tupleSeat seat) (Set.fromList (List.map tupleSeat (Set.toList avail.selected)))

        isUnavailable =
            Set.member (tupleSeat seat) (Set.fromList (List.map tupleSeat (Set.toList avail.unavailable)))
    in
    if isSelected then
        button [ Attr.class "reserved-seat" ] (viewSeatKind seat)

    else if isUnavailable then
        button [ Attr.class "unavailable-seat" ] (viewSeatKind seat)

    else
        button [ Attr.class "free-seat" ] (viewSeatKind seat)

tupleSeat : Seat -> ( Char, Int )
tupleSeat seat =
    ( seat.row, seat.column )

--SLIGHTLY more reasonable. if viewSeat fails, now at least NoSeat is shown as not having a seat number. still bad!
viewSeatKind : Seat -> List (Html msg)
viewSeatKind seat =
    case seat.kind of
        WheelchairSeat ->
            [ text (String.fromInt seat.column), text "♿" ]

        RegularSeat ->
            [ text (String.fromInt seat.column), text "💺" ]

        NoSeat ->
            []



{-| css plan:
movie card is split into 3 sections: top left, top right, and bottom
top left: image
top right: rating (button for now as placeholder graphic) and title
description directly under
bottom half: dedicated to showings
-}
viewMovieCard :
    Date
    -> Cinema
    -> Movie
    -> Html msg
viewMovieCard today cinema movie =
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
        , viewMovieShowings today (List.filter (\s -> s.movie_id == movie.id) cinema.showings)

        --, a [ Attr.href movie.trailer_link ] [ text "trailer" ] --maybe not for simple start. prob img would be clickable for this anyway
        ]


viewMovieShowings : Date -> List Showing -> Html msg
viewMovieShowings today showings =
    div [ Attr.class "movie-showings" ]
        (List.map (viewDay showings today) (U.unique (List.map (\s -> C.dateFromPosix Time.utc s.posix) showings)))


viewDay : List Showing -> Date -> Date -> Html msg
viewDay showings today date =
    let
        dayShowings =
            List.filter (\s -> C.dateFromPosix Time.utc s.posix == date) showings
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


viewFlag : List Showing -> String -> Html msg
viewFlag dayShowings flag =
    let
        groupShowings =
            List.filter (\s -> s.flag == flag) dayShowings
    in
    div [ Attr.class "flag-group" ]
        [ h5 [] [ text flag ]
        , div [ Attr.class "showings" ] (List.map viewMovieShowing groupShowings)
        ]


viewMovieShowing : Showing -> Html msg
viewMovieShowing showing =
    let
        hhmm =
            C.timeFromPosix Time.utc showing.posix
    in
    div [ Attr.class "showing" ]
        [ a [ Attr.class "button", Attr.class "showing-button", Attr.href ("/showing/" ++ String.fromInt showing.id) ]
            [ text
                (C.formatTime hhmm.hour hhmm.minute)
            ]
        ]
