module Calender exposing (..)

import Time
import Types exposing (..)
import Time exposing (toHour)
import Time exposing (toMinute)



--rename toFORMAT?


zeroPad : Int -> String
zeroPad n =
    String.padLeft 2 '0' (String.fromInt n)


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


dateFromPosix : Time.Zone -> Time.Posix -> Date
dateFromPosix zone posix =
    { year = Time.toYear zone posix
    , month = intFromMonth (Time.toMonth zone posix)
    , day = Time.toDay zone posix
    }


timeFromPosix : Time.Zone -> Time.Posix -> Time
timeFromPosix zone posix =
    { hour = Time.toHour zone posix
    , minute = Time.toMinute zone posix
    }


formatDate : Date -> String
formatDate d =
    zeroPad d.day ++ "/" ++ zeroPad d.month ++ "/" ++ String.fromInt d.year


formatTime : Time.Zone -> Time.Posix -> String
formatTime zone posix =
    zeroPad (toHour zone posix)
        ++ ":"
        ++ zeroPad (toMinute zone posix)



--end of calender

--sub .10 prices do not display correctly. zeropad necessary
penniesToPricestring : Pennies -> String
penniesToPricestring (Pennies i) =
    let
        pennies =
            String.fromInt i

        strlen =
            String.length pennies

        penniesCost =
            String.slice (strlen - 2) strlen pennies

        poundsCost =
            String.slice 0 (strlen - 2) pennies
    in
    poundsCost ++ "." ++ penniesCost