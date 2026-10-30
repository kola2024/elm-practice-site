module Main exposing (main)

import Browser
import Browser.Navigation as Nav
import Html exposing (..)
import Html.Attributes as Attr
import Html.Events
import Http
import Json.Decode as D
import Time
import Url exposing (Protocol(..), Url)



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
    , age_rating : String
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
    , time : Int
    , cinema : Remote Cinema
    }


init : () -> Url -> Nav.Key -> ( Model, Cmd Msg )
init _ url key =
    ( { key = key, url = url, time = 1767225600, cinema = Loading }
      --time: 1/1/26 00:00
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

            Failure err ->
                text (httpErrorToString err)

            Success cinema ->
                div [ Attr.class "movies" ]
                    --unecessary div?
                    [ div [ Attr.class "movie-cards" ] (List.map (viewMovieCard cinema) cinema.movies)
                    , button [ Html.Events.onClick Refetch ] [ text "Reload" ]
                    ]
        ]
    }



{- css plan:
   movie card is split into 3 sections: top left, top right, and bottom
   top left: image
   top right: rating (button for now as placeholder graphic) and title
              description directly under
   bottom half: dedicated to showings
-}


viewMovieCard :
    Cinema
    -> Movie
    -> Html msg --
viewMovieCard cinema movie =
    div [ Attr.class "movie-card" ]
        [ div [ Attr.class "movie-image" ]
            [ img [ Attr.src movie.image_link ] []
            ]
        , div [ Attr.class "movie-info" ]
            [ h2 [] [ text (movie.title ++ " (" ++ String.fromInt movie.release_year ++ ")") ]
            , div [ Attr.class "movie-sub-info" ]
                [ button [] [ text movie.age_rating ]
                , p [] [ text (String.fromInt movie.minutes ++ "m") ]
                ]
            , p [] [ text movie.description ]
            ]
        , div [ Attr.class "movie-showings" ]
            (List.map viewShowing (findShowingsByMovie movie.id cinema.showings))

        --, a [ Attr.href movie.trailer_link ] [ text "trailer" ] --maybe not for simple start. prob img would be clickable for this anyway
        ]


viewShowing : Showing -> Html msg
viewShowing showing =
    let
        posix : Time.Posix
        posix =
            Time.millisToPosix (showing.time * 1000)

        hour : Int
        hour =
            Time.toHour Time.utc posix

        minute : Int
        minute =
            Time.toMinute Time.utc posix
    in
    div [ Attr.class "showing" ]
        [ button [] [ text (zeroPad hour ++ ":" ++ zeroPad minute) ]
        ]



-- SIMPLE FUNCTIONS


findById : Int -> List { a | id : Int } -> Maybe { a | id : Int }
findById id items =
    items
        |> List.filter (\item -> item.id == id)
        |> List.head


findShowingsByMovie : Int -> List Showing -> List Showing
findShowingsByMovie id showings =
    showings
        |> List.filter (\showing -> showing.movie_id == id)


httpErrorToString : Http.Error -> String
httpErrorToString err =
    case err of
        Http.BadBody msg ->
            "bad body: " ++ msg

        Http.BadStatus status ->
            "bad status: " ++ String.fromInt status

        Http.BadUrl url ->
            "bad url: " ++ url

        Http.Timeout ->
            "timeout"

        Http.NetworkError ->
            "network error"

zeroPad : Int -> String
zeroPad n =
    String.padLeft 2 '0' (String.fromInt n)

