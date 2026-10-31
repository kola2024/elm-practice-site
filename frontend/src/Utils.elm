module Utils exposing (..)

import Http
import Set exposing (Set)
import Time
import Types exposing (..)
import Url exposing (Protocol(..))
import Calender as C

--ideal.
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



--ideal
unique : List comparable -> List comparable
unique list =
    list |> Set.fromList |> Set.toList


-- constructor type thing. was thinking about putting this in types like oop but it seems wrong. maybe just in main above where it is used would be better

