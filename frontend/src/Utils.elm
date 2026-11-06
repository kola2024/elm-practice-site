module Utils exposing (..)

import Http
import Set
import Types exposing (..)
import Url exposing (Protocol(..))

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

unique : List comparable -> List comparable
unique list =
    list |> Set.fromList |> Set.toList

findById : Int -> List { a | id : Int } -> Maybe { a | id : Int }
findById id items =
    items
        |> List.filter (\item -> item.id == id)
        |> List.head

--just named differently for the one type that uses it.
findByScreenId : Int -> List { a | screen_id : Int } -> Maybe { a | screen_id : Int }
findByScreenId id items =
    items
        |> List.filter (\item -> item.screen_id == id)
        |> List.head