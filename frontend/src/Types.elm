module Types exposing (..)

import Http
import Time
import Set exposing (Set)


type alias Cinema =
    { showings : List Showing
    , screens : List Screen
    , movies : List Movie
    }


type alias Showing =
    { id : Int
    , screen_id : Int
    , movie_id : Int
    , posix : Time.Posix
    , flag : String
    }


type alias Screen =
    { id : Int
    , layout : List Row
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


type alias Row =
    { id : Char
    , seats : List Seat
    }


type alias Seat =
    { column : Int
    , row : Char
    , kind : SeatType
    }


type SeatType
    = WheelchairSeat
    | RegularSeat
    | NoSeat

type alias Availability =
    { showing_id : Int
    , unavailable: Set Seat
    , selected: Set Seat

    }


type alias Date =
    { year : Int
    , month : Int
    , day : Int
    }


type alias Time =
    { hour : Int
    , minute : Int
    }



--


type Remote a
    = Loading
    | Failure Http.Error
    | Success a
