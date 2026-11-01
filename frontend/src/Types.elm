module Types exposing (..)

import Http
import Time

type alias Cinema =
    { nextId : NextId
    , showings : List Showing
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
    , time : Time.Posix
    , flags : List String
    }

type alias LocalShowing =
    { date : Date
    , hour : Int
    , minute : Int
    , flags : String
    }

{-| year, month, day -}
type alias Date =
    ( Int
    , Int
    , Int
    )

type alias Screen =
    { id : Int
    , layout_id : Int
    }

type alias Layout =
    { id : Int
    , data : List String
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


    -- idk? different from the rest 
type Remote a
    = Loading
    | Failure Http.Error
    | Success a