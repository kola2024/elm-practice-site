module CustomUtils exposing (..)
import Url exposing (Protocol(..))
import Http
import Set exposing (Set)
import Time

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

unique : List comparable -> List comparable
unique list =
    list |> Set.fromList |> Set.toList



findById : Int -> List { a | id : Int } -> Maybe { a | id : Int }
findById id items =
    items
        |> List.filter (\item -> item.id == id)
        |> List.head


dateFromPosix : Time.Zone -> Time.Posix -> ( Int, Int, Int )
dateFromPosix zone posix =
    ( Time.toYear zone posix
    , intFromMonth (Time.toMonth zone posix)
    , Time.toDay zone posix
    )

--;/
intFromMonth : Time.Month -> Int
intFromMonth m =
    case m of
        Time.Jan ->
            1

        Time.Feb ->
            2

        Time.Mar ->
            3

        Time.Apr ->
            4

        Time.May ->
            5

        Time.Jun ->
            6

        Time.Jul ->
            7

        Time.Aug ->
            8

        Time.Sep ->
            9

        Time.Oct ->
            10

        Time.Nov ->
            11

        Time.Dec ->
            12

