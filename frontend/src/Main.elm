module Main exposing (main)

import Browser
import Browser.Navigation as Nav
import Html exposing (..)
import Html.Events
import Http
import Json.Decode as D
import Url exposing (Url)
import Url exposing (Protocol(..))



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


type alias Cinema =
    { nextId : NextId
    , showings : List Showing
    , screens : List Screen
    , layouts : List Layout
    , movies : List Movie
    }


type alias NextId =
    { screen : Int
    , movie : Int
    , showing : Int
    , layout : Int
    }


type alias Showing =
    { id : Int
    , screen_id : Int
    , movie_id : Int
    , time : Int
    , flags : List String
    }


type alias Screen =
    { id : Int
    , layout_id : Int
    }


type alias Layout =
    { id : Int
    , data : List String
    }


type alias Movie =
    { id : Int
    , title : String
    , minutes : Int
    , release_year : Int
    , description : String
    , age_rating : Int
    , image_link : String
    , trailer_link : String
    }


type Remote a
    = Loading
    | Failure Http.Error
    | Success a


type alias Model =
    { key : Nav.Key
    , url : Url
    , cinema : Remote Cinema
    }


init : () -> Url -> Nav.Key -> ( Model, Cmd Msg )
init _ url key =
    ( { key = key, url = url, cinema = Loading }
    , fetchCinema
    )



-- HTTP


-- fetchUser : Int -> Cmd Msg
-- fetchUser id =
--     Http.get
--         { url = "/xxx/" ++ String.fromInt id
--         , expect = Http.expectJson GotXxx cinemaDecoder
--         }

fetchCinema : Cmd Msg
fetchCinema =
    Http.get
    { url = "/all"
    , expect = Http.expectJson GotCinema cinemaDecoder
    }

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
        (D.field "time" D.int)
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
        (D.field "layout_id" (D.list D.string))

movieDecoder : D.Decoder Movie
movieDecoder =
    D.map8 Movie
    (D.field "id"           D.int)
    (D.field "title"        D.string)
    (D.field "minutes"      D.int)
    (D.field "release_year" D.int)
    (D.field "description"  D.string)
    (D.field "age_rating"   D.int)
    (D.field "image_link"   D.string)
    (D.field "trailer_link" D.string)

cinemaDecoder : D.Decoder Cinema
cinemaDecoder =
    D.map5 Cinema
        (D.field "next_id" nextIdDecoder)
        (D.field "showings" (D.list showingDecoder))
        (D.field "screens" (D.list screenDecoder))
        (D.field "layouts" (D.list layoutDecoder))
        (D.field "movies" (D.list movieDecoder))



--D.array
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

            Failure _ ->
                text "Something went wrong."

            Success user ->
                div []
                    [ h1 [] [ text Cinema.nextId ]
                    , button [ Html.Events.onClick Refetch ] [ text "Reload" ]
                    ]
        ]
    }
