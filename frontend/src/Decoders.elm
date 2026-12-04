module Decoders exposing (..)

import Json.Decode as D
import Time
import Types exposing (..)


posixDecoder : D.Decoder Time.Posix
posixDecoder =
    D.int
        |> D.map (\seconds -> Time.millisToPosix (seconds * 1000))


showingDecoder : D.Decoder Showing
showingDecoder =
    D.map5 Showing
        (D.field "id" D.int)
        (D.field "screen_id" D.int)
        (D.field "movie_id" D.int)
        (D.field "time" posixDecoder)
        (D.field "flag" D.string)


screenDecoder : D.Decoder Screen
screenDecoder =
    D.map2 Screen
        (D.field "id" D.int)
        (D.field "layout" layoutDecoder)


layoutDecoder : D.Decoder (List Row)
layoutDecoder =
    D.string |> D.andThen (\s -> D.succeed (parseLayout s))


parseLayout : String -> List Row
parseLayout data =
    let
        rows_data =
            String.split "/" data

        i : List Char
        i =
            List.map Char.fromCode (List.range 65 (65 + List.length rows_data - 1))
    in
    List.map2 makeRow i (charsFromData data)


charsFromData : String -> List (List Char)
charsFromData data =
    List.map String.toList (String.split "/" data)


makeRow : Char -> List Char -> Row
makeRow id l =
    let
        i =
            List.range 1 (List.length l)
    in
    { id = id
    , seats = List.map2 (makeSeat id) i l
    }


makeSeat : Char -> Int -> Char -> Seat
makeSeat row col kindChar =
    let
        kind : SeatType
        kind =
            case kindChar of
                'W' ->
                    WheelchairSeat

                '|' ->
                    RegularSeat

                _ ->
                    NoSeat
    in
    { row = row
    , column = col
    , kind = kind
    }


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
    D.map3 Cinema
        (D.field "showings" (D.list showingDecoder))
        (D.field "screens" (D.list screenDecoder))
        (D.field "movies" (D.list movieDecoder))


unavailableDecoder : D.Decoder Unavailability
unavailableDecoder =
    D.map2 Unavailability
        (D.field "showing_id" D.int)
        (D.field "unavailable" (D.list seatDecoder))


seatDecoder : D.Decoder SeatId
seatDecoder =
    D.map2 mSeatId
        (D.field "column" D.int)
        (D.field "row" D.string |> D.andThen (\s -> D.succeed (Maybe.withDefault ' ' (List.head (String.toList s)))))


paymentDataDecoder : D.Decoder PaymentData
paymentDataDecoder =
    D.map3 PaymentData
        (D.field "tickets" (D.list ticketDecoder))
        (D.succeed [])
        (D.succeed Nothing)


ticketDecoder : D.Decoder Ticket
ticketDecoder =
    D.map4 Ticket
        (D.field "id" D.int)
        (D.field "text" D.string)
        (D.field "subtext" D.string)
        (D.field "price" penniesDecoder)


penniesDecoder : D.Decoder Pennies
penniesDecoder =
    D.map Pennies D.int


boolDecoder : D.Decoder Bool
boolDecoder =
    D.bool
