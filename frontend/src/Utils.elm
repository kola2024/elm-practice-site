module Utils exposing (..)

import Html exposing (a)
import Http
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



--O(n^2)


unique : List a -> List a
unique list =
    List.foldl
        (\b bb ->
            if List.member b bb then
                bb

            else
                b :: bb
        )
        []
        list
        |> List.reverse


findById : Int -> List { a | id : Int } -> Maybe { a | id : Int }
findById id items =
    items
        |> List.filter (\item -> item.id == id)
        |> List.head



{- exists so Maybe.withDefault can exists with the prettyEmpties 😥
   needed because otherwise log funcs are evaluated early
-}


prettyDefaultMaybe : (() -> a) -> Maybe a -> a
prettyDefaultMaybe unit maybe =
    case maybe of
        Just a ->
            a

        Nothing ->
            unit ()
