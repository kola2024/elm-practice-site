module Calender exposing (..)

import Time
import Types exposing (..)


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
    ( Time.toYear zone posix
    , intFromMonth (Time.toMonth zone posix)
    , Time.toDay zone posix
    )


formatDate : Date -> String
formatDate ( year, month, day ) =
    zeroPad day ++ "/" ++ zeroPad month ++ "/" ++ String.fromInt year


formatTime : Int -> Int -> String
formatTime hour minute =
    zeroPad hour
        ++ ":"
        ++ zeroPad minute
