module Main exposing (main)

import Browser
import Browser.Navigation as Nav
import CustomUtils as U
import Html exposing (..)
import Html.Attributes as Attr
import Html.Events
import Http
import Json.Decode as D
import Set exposing (Set)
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
    , time : Time.Posix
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
    , time : Time.Posix
    , cinema : Remote Cinema
    }


init : () -> Url -> Nav.Key -> ( Model, Cmd Msg )
init _ url key =
    ( { key = key, url = url, time = Time.millisToPosix (1767225600 * 1000), cinema = Loading }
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
                text (U.httpErrorToString err)

            Success cinema ->
                div [ Attr.class "movies" ]
                    --unecessary div?
                    [ div [ Attr.class "movie-cards" ] (List.map (viewMovieCard Time.utc cinema) cinema.movies)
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
        , viewMovieShowings zone (findShowingsByMovie movie.id cinema.showings) --old

        --, a [ Attr.href movie.trailer_link ] [ text "trailer" ] --maybe not for simple start. prob img would be clickable for this anyway
        ]


viewMovieShowings :
    Time.Zone
    -> List Showing
    -> Html msg --pass zone all the way through ?
viewMovieShowings zone movieShowings =
    div [ Attr.class "movie-showings" ]
        (List.map (viewDay zone movieShowings) (uniqueDates zone movieShowings))

--fts
uniqueDates : Time.Zone -> List Showing -> List ( Int, Int, Int )
uniqueDates zone showings =
    Set.toList (Set.fromList (List.map (dateLambda zone) showings)) --@lambda
dateLambda : Time.Zone -> Showing -> ( Int, Int, Int )
dateLambda zone showing =
    U.dateFromPosix zone showing.time

--ViewDate :
viewDay : Time.Zone -> List Showing -> ( Int, Int, Int ) -> Html msg
viewDay zone showings date =
    let
        dayShowings =
            List.filter (isOnDate zone date) showings
    in
    div [ Attr.class "day" ]
        [ h3 [] [ text (formatDate date) ]
        , div [ Attr.class "flag-showings" ]
            (List.map (viewFlagGroup zone dayShowings) (uniqueFlags dayShowings))
        ]
uniqueFlags : List Showing -> List String
uniqueFlags showings =
    Set.toList (Set.fromList (List.map concatFlags showings))
isOnDate : Time.Zone -> ( Int, Int, Int ) -> Showing -> Bool
isOnDate zone date showing =
    dateLambda zone showing == date

formatDate : ( Int, Int, Int ) -> String
formatDate ( year, month, day ) =
    String.fromInt day ++ "/" ++ String.fromInt month ++ "/" ++ String.fromInt year

viewFlagGroup : Time.Zone -> List Showing -> String -> Html msg
viewFlagGroup zone dayShowings flag =
    let
        groupShowings =
            List.filter (hasFlag flag) dayShowings
    in
    div [ Attr.class "flag-group" ]
        [ h4 [] [ text (flag) ]
        , div [] (List.map (viewShowing zone) groupShowings)
        ]
hasFlag : String -> Showing -> Bool
hasFlag flag showing =
    concatFlags showing == flag


viewShowing : Time.Zone -> Showing -> Html msg
viewShowing zone showing =
    div [ Attr.class "showing" ]
        [ button []
            [ text
                (U.zeroPad (Time.toHour zone showing.time)
                    ++ ":"
                    ++ U.zeroPad (Time.toMinute zone showing.time)
                )
            ]
        ]



--outdated
--viewDateShowings :


concatFlags : Showing -> String
concatFlags showing =
    String.join " " showing.flags



-- uniqueFlags :
--     List (List String)
--     -> List String --alternatively, replace L(LS) with just an LS and apply concat before use
-- uniqueFlags flags =

-- viewShowing : Showing -> Html msg
-- viewShowing showing =
--     let
--         hour : Int
--         hour =
--             Time.toHour Time.utc showing.time
--         minute : Int
--         minute =
--             Time.toMinute Time.utc showing.time
--     in
--     div [ Attr.class "showing" ]
--         [ button [] [ text (zeroPad hour ++ ":" ++ zeroPad minute) ]
--         ]


findShowingsByMovie : Int -> List Showing -> List Showing
findShowingsByMovie id showings =
    showings
        |> List.filter (\showing -> showing.movie_id == id)



--set of dates for a given movie


findShowingsByDate : ( Int, Int, Int ) -> List Showing -> List Showing
findShowingsByDate date movieShowings =
    movieShowings
        |> List.filter (\showing -> U.dateFromPosix Time.utc showing.time == date)



--list of flags for a given date
