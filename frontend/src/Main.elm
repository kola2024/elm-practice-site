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
import Url exposing (Protocol(..), Url)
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



-- MODEL


type alias Model =
    { key : Nav.Key
    , url : Url
    , localDate : Date
    , cinema : Remote Cinema
    }


init : () -> Url -> Nav.Key -> ( Model, Cmd Msg )
init _ url key =
    ( { key = key, url = url, localDate = (2026, 1, 1), cinema = Loading }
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
    | UrlChanged Url
    | GotCinema (Result Http.Error Cinema)
    | Refetch


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        LinkClicked (Browser.Internal url) ->
            ( model, Nav.pushUrl model.key (Url.toString url) )

        LinkClicked (Browser.External href) ->
            ( model, Nav.load href )

        UrlChanged url ->
            ( { model | url = url }, Cmd.none )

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
                div [ Attr.class "movies" ]
                    --unecessary div?
                    [ div [ Attr.class "movie-cards" ] (List.map (viewMovieCard Time.utc model.localDate cinema) cinema.movies)
                    , button [ Html.Events.onClick Refetch ] [ text "Reload" ]
                    ]
        ]
    }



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
    { date = C.dateFromPosix zone showing.time
    , hour = Time.toHour zone showing.time
    , minute = Time.toMinute zone showing.time
    , flags = String.join " " showing.flags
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
        [ h3 [] [ text (if date == today then "Today" else C.formatDate date) ]
        , div [ Attr.class "flag-showings" ]
            (List.map (viewFlag dayShowings) (U.unique (List.map .flags dayShowings)))
        ]

viewFlag : List LocalShowing -> String -> Html msg
viewFlag dayShowings flag =
    let
        groupShowings =
            List.filter (\s -> s.flags == flag) dayShowings
    in
    div [ Attr.class "flag-group" ]
        [ h5 [] [ text flag ]
        , div [ Attr.class "showings"] (List.map viewShowing groupShowings)
        ]


viewShowing : LocalShowing -> Html msg
viewShowing showing =
    div [ Attr.class "showing" ]
        [ button []
            [ text
                (C.zeroPad showing.hour
                    ++ ":"
                    ++ C.zeroPad showing.minute
                )
            ]
        ]