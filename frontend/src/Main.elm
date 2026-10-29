module Main exposing (main)

import Array exposing (Array)
import Browser
import Browser.Navigation as Nav
import Html exposing (..)
import Html.Events
import Http
import Json.Decode as D
import Url exposing (Url)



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
    , fetchUser 1
    )



-- HTTP


fetchUser : Int -> Cmd Msg
fetchUser id =
    Http.get
        { url = "/users/" ++ String.fromInt id
        , expect = Http.expectJson GotUser userDecoder
        }


userDecoder : D.Decoder User
userDecoder =
    D.map3 User
        (D.field "id" D.int)
        (D.field "name" D.string)
        (D.field "role" D.string)



--D.array
-- UPDATE


type Msg
    = LinkClicked Browser.UrlRequest
    | UrlChanged Url
    | GotUser (Result Http.Error User)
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

        GotUser (Ok user) ->
            ( { model | user = Success user }, Cmd.none )

        GotUser (Err err) ->
            ( { model | user = Failure err }, Cmd.none )

        Refetch ->
            ( { model | user = Loading, global_id = model.global_id + 1 }, fetchUser (Basics.modBy (users + 1) model.global_id) )



-- VIEW


view : Model -> Browser.Document Msg
view model =
    { title = "elm+backend"
    , body =
        [ case model.user of
            Loading ->
                text "Loading..."

            Failure _ ->
                --/purpose of the underscore?
                text "Something went wrong."

            Success user ->
                div []
                    [ h1 [] [ text user.name ]
                    , button [ Html.Events.onClick Refetch ] [ text "Reload" ]
                    ]
        ]
    }
