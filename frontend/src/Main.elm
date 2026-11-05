module Main exposing (main)

import Browser
import Browser.Navigation as Nav
import Calender as C
import Decoders as D
import Html exposing (..)
import Html.Attributes as Attr
import Html.Events
import Http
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
    }


init : () -> Url.Url -> Nav.Key -> ( Model, Cmd Msg )
init _ url key =
    ( { key = key, route = toRoute url, localDate = ( 2026, 1, 1 ), cinema = Loading }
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
                [ div [ Attr.class "movie-cards" ] (List.map (viewMovieCard Time.utc model.localDate cinema) cinema.movies)
                , button [ Html.Events.onClick Refetch ] [ text "Reload" ]
                ]

        Showing id ->
            case
                U.findById id (List.map (showingToLocal Time.utc) cinema.showings)
                    --WOW! this looks awful! trust me it looked super nice unformatted. maybe we can not use pipes? or do a function
                    |> Maybe.andThen
                        (\sh ->
                            U.findById sh.movie_id cinema.movies
                                |> Maybe.andThen
                                    (\m ->
                                        U.findById sh.screen_id cinema.screens
                                            |> Maybe.andThen
                                                (\sc ->
                                                    U.findById sc.layout_id cinema.layouts
                                                        |> Maybe.map (\l -> ShowingDetails sh sc l m)
                                                )
                                    )
                        )
            of
                Nothing ->
                    h1 [] [ text "this page should not exist." ]

                Just { showing, screen, layout, movie } ->
                    div []
                        [ h1 [] [ text ("showing for " ++ movie.title ++ " at " ++ C.formatTime showing.hour showing.minute ++ " for screen " ++ String.fromInt screen.id) ]
                        , viewLayout layout.data --parse somehow to split up data
                        ]

        Unknown ->
            h1 [] [ text "this page should not exist. href is WRONG." ]


viewLayout : String -> Html Msg
viewLayout layout =
    let
        seats : List (List Char)
        seats =
            List.map String.toList (String.split "/" layout)
    in
    div []
        (List.map viewRow seats)


viewRow : List Char -> Html Msg
viewRow row =
    div []
        (List.map viewSeat row)


viewSeat : Char -> Html msg
viewSeat seat =
    case seat of
        'W' ->
            button [ Attr.class "wheelchair-seat" ] [ text "w" ]

        '|' ->
            button [ Attr.class "standard-seat" ] [ text "s" ]

        _ ->
            button [ Attr.class "no-seat" ] []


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


showingToLocal : Time.Zone -> Showing -> LocalShowing
showingToLocal zone showing =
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
            List.map (showingToLocal zone) movieShowings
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
        [ a [ Attr.class "button", Attr.href ("/showing/" ++ String.fromInt showing.id) ]
            [ text
                (C.formatTime showing.hour showing.minute)
            ]
        ]
