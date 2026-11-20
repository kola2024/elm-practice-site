module Types exposing (..)

import Http
import Set exposing (Set)
import Time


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
    , unavailable : Set SeatId
    , selected : Set SeatId
    }


type Userdata
    = Pdata PaymentData
    | NoUserdata


type alias PaymentData =
    { ticket_types : List Ticket
    , selected_tickets : List Ticket
    , confirmationState : Maybe Bool -- true: confirmed, false: rejected, nothing: NA
    }


type alias Ticket =
    { id : Int
    , text : String
    , subtext : String
    , price : Pennies
    }


type Pennies
    = Pennies Int


penniesToInt : Pennies -> Int
penniesToInt (Pennies i) =
    i


type alias Date =
    { year : Int
    , month : Int
    , day : Int
    }


type alias Time =
    { hour : Int
    , minute : Int
    }


type alias Unavailability =
    { showing_id : Int
    , unavailable : List SeatId
    }


type alias SeatId =
    ( Int
    , Char
    )


mSeatId : Int -> Char -> SeatId
mSeatId i c =
    ( i, c )



--


type Remote a
    = Loading
    | Failure Http.Error
    | Success a
