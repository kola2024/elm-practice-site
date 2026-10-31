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
    , time : Time.Posix
    , cinema : Remote Cinema
    }


init : () -> Url -> Nav.Key -> ( Model, Cmd Msg )
init _ url key =
    ( { key = key, url = url, time = Time.millisToPosix (1767225600 * 1000), cinema = Loading }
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
                    [ div [ Attr.class "movie-cards" ] (List.map (viewMovieCard Time.utc cinema) cinema.movies)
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
|-}


viewMovieCard :
    Time.Zone
    -> Cinema
    -> Movie
    -> Html msg
viewMovieCard zone cinema movie =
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
        , viewMovieShowings zone (findShowingsByMovie movie.id cinema.showings)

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
    -> List Showing
    -> Html msg
viewMovieShowings zone movieShowings =
    let
        localShowings =
            List.map (showingToLocal zone) movieShowings
    in
    div [ Attr.class "movie-showings" ]
        (List.map (viewDay localShowings) (U.unique (List.map .date localShowings)))


viewDay : List LocalShowing -> Date -> Html msg
viewDay showings date =
    let
        dayShowings =
            List.filter (\s -> s.date == date) showings
    in
    div [ Attr.class "day" ]
        [ h3 [] [ text (formatDate date) ]
        , div [ Attr.class "flag-showings" ]
            (List.map (viewFlag dayShowings) (U.unique (List.map .flags dayShowings)))
        ]


formatDate : Date -> String
formatDate ( year, month, day ) =
    String.fromInt day ++ "/" ++ String.fromInt month ++ "/" ++ String.fromInt year


viewFlag : List LocalShowing -> String -> Html msg
viewFlag dayShowings flag =
    let
        groupShowings =
            List.filter (\s -> s.flags == flag) dayShowings
    in
    div [ Attr.class "flag-group" ]
        [ h4 [] [ text flag ]
        , div [] (List.map viewShowing groupShowings)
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


findShowingsByMovie : Int -> List Showing -> List Showing
findShowingsByMovie id showings =
    showings
        |> List.filter (\showing -> showing.movie_id == id)
