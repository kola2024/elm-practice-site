module Types exposing (..)

import Http
import Time


type alias Cinema =
    { showings : List Showing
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
    , posix : Time.Posix
    , flag : String
    }

type alias ShowingDetails =
    { showing : Showing
    , screen : Screen
    , layout : Layout
    , movie : Movie
    , availability : Availability
    }


type alias Row =
    { id : Char
    , seats : List Seat
    }


type alias Seat =
    { column : Int
    , row : Char
    , kind : SeatType
    , avail : SeatAvail
    }


type SeatType
    = WheelchairSeat
    | RegularSeat
    | NoSeat


type SeatAvail
    = Reserved
    | Free
    | Unavailable

type alias Date =
    { year: Int
    , month: Int
    , day: Int
    }

type alias Time =
    { hour: Int
    , minute: Int
    }


type alias Screen =
    { id : Int
    , layout_id : Int
    }


type alias Layout =
    { id : Int
    , data : String
    }


type alias Availability =
    { screen_id : Int
    , data : List Row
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



-- 


type Remote a
    = Loading
    | Failure Http.Error
    | Success a
