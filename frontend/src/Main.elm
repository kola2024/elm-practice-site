module Main exposing (main)

import Browser
import Browser.Navigation as Nav
import Calender as C
import Decoders as D
import Html exposing (..)
import Html.Attributes as Attr exposing (selected)
import Html.Events
import Http
import Set exposing (Set)
import Time
import Types exposing (..)
import Url exposing (Protocol(..))
import Url.Parser as Parser exposing ((</>))
import Utils as U



-- MAIN


main : Program () Model Msg
main =
    Browser.application
        { init = init
        , view = view
        , update = update
        , subscriptions = \_ -> Sub.none
        , onUrlRequest = LinkClicked
        , onUrlChange = UrlChanged
        }



-- ROUTING


type Route
    = Home
    | Showing Int
    | Payment
    | Unknown


routeParser : Parser.Parser (Route -> a) a
routeParser =
    Parser.oneOf
        [ Parser.map Home Parser.top
        , Parser.map Showing (Parser.s "showing" </> Parser.int)
        , Parser.map Payment (Parser.s "payment")
        ]


toRoute : Url.Url -> Route
toRoute url =
    Maybe.withDefault Unknown (Parser.parse routeParser url)



--some initial data must be passed to the model (rn just a Maybe Availability for the one page that needs data but can do union later)
-- zerod data works fine but actual data: two options: http request from backend OR derive from cinema.showings
-- http is more realistic and practical and separation of psuedo mutable vs immutable would be good


loadRoute : Route -> Cmd Msg
loadRoute route =
    case route of
        Showing id ->
            fetchAvailability id

        Payment ->
            fetchPaymentData

        _ ->
            Cmd.none


fetchAvailability : Int -> Cmd Msg
fetchAvailability id =
    Http.get
        { url = "/availability/" ++ String.fromInt id
        , expect = Http.expectJson GotAvailability D.unavailableDecoder
        }


fetchPaymentData : Cmd Msg
fetchPaymentData =
    Http.get
        { url = "/paymentdata"
        , expect = Http.expectJson GotPaymentData D.paymentDataDecoder
        }


fetchCinema : Cmd Msg
fetchCinema =
    Http.get
        { url = "/all"
        , expect = Http.expectJson GotCinema D.cinemaDecoder
        }



-- no actual payment is done. just price is checked. if this was real would also pass a payment info struct of sorts


fetchPaymentConfirmation : List Ticket -> Pennies -> Cmd Msg
fetchPaymentConfirmation selected cost =
    Http.get
        { url = "/paymentConfirm/" ++ String.fromInt (penniesToInt cost) ++ "/" ++ parseSelectedTickets selected
        , expect = Http.expectJson GotPaymentConfirmation D.boolDecoder
        }


parseUnavailability : Unavailability -> Availability
parseUnavailability unavail =
    { showing_id = unavail.showing_id
    , unavailable = Set.fromList unavail.unavailable
    , selected = Set.empty
    }


parseSelectedTickets : List Ticket -> String
parseSelectedTickets selected =
    -- tickets -> ints -> strings -> string
    List.map (\t -> t.id) selected
        |> List.map (\i -> String.fromInt i)
        |> String.concat



-- MODEL


type alias Model =
    { key : Nav.Key
    , route : Route
    , localDate : Date
    , cinema : Remote Cinema
    , availability : Remote Availability
    , userdata : Remote Userdata
    }


init : () -> Url.Url -> Nav.Key -> ( Model, Cmd Msg )
init _ url key =
    let
        route =
            toRoute url
    in
    ( { key = key
      , route = toRoute url
      , localDate = { year = 2026, month = 1, day = 1 }
      , cinema = Loading
      , availability = Loading
      , userdata = Loading
      }
      --time: 1/1/26 00:00
    , Cmd.batch [ fetchCinema, loadRoute route ]
    )



-- AWFUL GARBAGE
--so, what these are are fallback/default values with logging. realistrically they cannot be triggered (and log if they do). this is awful design but im not sure the idiomatic way
-- im leaving them for now. at end can go back and  solve


prettyEmptyScreen : () -> Screen
prettyEmptyScreen _ =
    Debug.log "SCREEN NOT FOUND"
        { layout = [], id = 0 }


prettyEmptyShowing : () -> Showing
prettyEmptyShowing _ =
    Debug.log "SHOWING NOT FOUND"
        { id = 0, screen_id = 0, movie_id = 0, posix = Time.millisToPosix 0, flag = "" }


prettyEmptyMovie : () -> Movie
prettyEmptyMovie _ =
    Debug.log "MOVIE NOT FOUND"
        { title = "", minutes = 0, release_year = 0, description = "", age_rating = "", image_link = "", trailer_link = "", id = 0 }



-- UPDATE


type Msg
    = LinkClicked Browser.UrlRequest
    | UrlChanged Url.Url
    | GotCinema (Result Http.Error Cinema)
    | Refetch
    | GotAvailability (Result Http.Error Unavailability)
    | SeatSelected Seat Availability
    | GotPaymentData (Result Http.Error PaymentData)
    | TicketSelected Ticket Bool
    | ConfirmTicketPayment (List Ticket) Pennies
    | GotPaymentConfirmation (Result Http.Error Bool)



-- | SeatSelected Availability Seat


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        LinkClicked request ->
            case request of
                Browser.Internal url ->
                    ( model, Nav.pushUrl model.key (Url.toString url) )

                Browser.External href ->
                    ( model, Nav.load href )

        UrlChanged url ->
            let
                route =
                    toRoute url
            in
            ( { model | route = route, userdata = Loading }, loadRoute route )

        -- userdata cleared every page
        GotCinema (Ok cinema) ->
            ( { model | cinema = Success cinema }, Cmd.none )

        GotCinema (Err err) ->
            ( { model | cinema = Failure err }, Cmd.none )

        Refetch ->
            ( { model | cinema = Loading }, fetchCinema )

        GotAvailability (Ok unavailability) ->
            ( { model | availability = Success (parseUnavailability unavailability) }, Cmd.none )

        GotAvailability (Err err) ->
            ( { model | availability = Failure err }, Cmd.none )

        GotPaymentData (Ok pdata) ->
            ( { model | userdata = Success (Pdata pdata) }, Cmd.none )

        GotPaymentData (Err err) ->
            ( { model | userdata = Failure err }, Cmd.none )

        -- ugly and bad. i would think itd be better to pass in the showing and whatnot instead of double deriving. rn doesnt matter though
        SeatSelected seat avail ->
            case model.cinema of
                Success cinema ->
                    let
                        screenId =
                            (U.prettyDefaultMaybe prettyEmptyShowing (U.findById avail.showing_id cinema.showings)).screen_id

                        screen =
                            U.prettyDefaultMaybe prettyEmptyScreen (U.findById screenId cinema.screens)
                    in
                    ( { model | availability = Success (updateReservedSeat seat screen.layout avail) }, Cmd.none )

                _ ->
                    ( model, Cmd.none )

        TicketSelected ticket add ->
            case model.userdata of
                Success userdata ->
                    case userdata of
                        Pdata data ->
                            case model.availability of
                                Success avail ->
                                    ( { model | userdata = Success (Pdata { data | selected_tickets = updateSelectedTicket data.selected_tickets avail.selected ticket add }) }, Cmd.none )

                                _ ->
                                    ( model, Cmd.none )

                        _ ->
                            ( model, Cmd.none )

                _ ->
                    ( model, Cmd.none )

        ConfirmTicketPayment selected pennies ->
            ( model, fetchPaymentConfirmation selected pennies )

        GotPaymentConfirmation (Ok b) ->
            case model.userdata of
                Success userdata ->
                    case userdata of
                        Pdata data ->
                            ( { model | userdata = Success (Pdata { data | confirmationState = Just b }) }, Cmd.none )

                        _ ->
                            ( model, Cmd.none )

                _ ->
                    ( model, Cmd.none )

        --this a little strange. typically id do a model, none BUT i am reusing this for resetting the confirmation state
        GotPaymentConfirmation (Err _) ->
            case model.userdata of
                Success userdata ->
                    case userdata of
                        Pdata data ->
                            ( { model | userdata = Success (Pdata { data | confirmationState = Nothing }) }, Cmd.none )

                        _ ->
                            ( model, Cmd.none )

                _ ->
                    ( model, Cmd.none )



-- returns an availability with only the selected seat inserted or removed from the selected set
--
-- checks layout if seat exists X
-- checks seatkind for noSeat X
-- checks unavail if seat is available to reserve X
-- finally checks selected to see if selected (removes or adds to set) X X


updateReservedSeat : Seat -> List Row -> Availability -> Availability
updateReservedSeat seat layout avail =
    let
        inLayout : Bool
        inLayout =
            List.any (\row -> List.member seat row.seats) layout

        seatId =
            tupleSeat seat

        inUnavail : Bool
        inUnavail =
            List.member seatId (Set.toList avail.unavailable)
    in
    if not inLayout || seat.kind == NoSeat || inUnavail then
        avail

    else
        { showing_id = avail.showing_id
        , unavailable = avail.unavailable
        , selected = updateSelected avail.selected seatId
        }



-- check seat is in set
-- if not: add, else remove


updateSelected : Set SeatId -> SeatId -> Set SeatId
updateSelected selected seatId =
    if Set.member seatId selected then
        Set.remove seatId selected

    else
        Set.insert seatId selected


updateSelectedTicket : List Ticket -> Set SeatId -> Ticket -> Bool -> List Ticket
updateSelectedTicket selected_tickets total_tickets ticket add =
    if add then
        if Set.size total_tickets > List.length selected_tickets then
            ticket :: selected_tickets

        else
            selected_tickets

    else
        removeFromList selected_tickets ticket



-- super cool! dont like recursion but it works here. alt solution would be to reorder the list (index 0 -> append) but elm lists are singly linked


removeFromList : List a -> a -> List a
removeFromList list elem =
    case list of
        [] ->
            []

        x :: xs ->
            if x == elem then
                xs

            else
                x :: removeFromList xs elem


view : Model -> Browser.Document Msg
view model =
    { title = "elm+backend.. 2"
    , body =
        [ case model.cinema of
            Loading ->
                text "Loading..."

            Failure err ->
                text (U.httpErrorToString err)

            Success cinema ->
                viewSite model.route model cinema model.availability
        ]
    }



-- unnecessary pass of many args?


viewSite : Route -> Model -> Cinema -> Remote Availability -> Html Msg
viewSite route model cinema remoteAvail =
    case route of
        Home ->
            div [ Attr.class "movies" ]
                --messy. later if expanded on put in own viewMovie
                --unecessary div?
                [ div [ Attr.class "movie-cards" ] (List.map (viewMovieCard model.localDate cinema) cinema.movies)
                , button [ Html.Events.onClick Refetch ] [ text "Reload" ]
                ]

        Showing id ->
            case
                cinema.showings
                    |> U.findById id
            of
                Nothing ->
                    h1 [] [ text "this page should not exist." ]

                Just showing ->
                    case remoteAvail of
                        Loading ->
                            text "loading"

                        Failure err ->
                            text (U.httpErrorToString err)

                        Success avail ->
                            viewShowing showing cinema avail

        Payment ->
            case remoteAvail of
                Success avail ->
                    case model.userdata of
                        Success userdata ->
                            viewPayment avail cinema userdata

                        Loading ->
                            div [] [ text "payment data loading" ]

                        Failure _ ->
                            div [] [ text "unable to connect to server" ]

                Failure _ ->
                    h1 [] [ text "fail" ]

                Loading ->
                    h1 [] [ text "unable to find seat data. please go back " ]

        Unknown ->
            h1 [] [ text "this page should not exist. href is WRONG." ]


{-| css plan:
payment is split into 3 sections:
showing info - generic info abt showing
ticket select - select out of no of seats selected the ticket types
confirm - total with button, leads to payment api pop up
-}
viewPayment : Availability -> Cinema -> Userdata -> Html Msg
viewPayment avail cinema userdata =
    let
        showing : Showing
        showing =
            case U.findById avail.showing_id cinema.showings of
                Nothing ->
                    prettyEmptyShowing ()

                Just s ->
                    s

        movie : Movie
        movie =
            case U.findById showing.movie_id cinema.movies of
                Just m ->
                    m

                Nothing ->
                    prettyEmptyMovie ()
    in
    case userdata of
        Pdata paymentData ->
            let
                ticketsTotal =
                    Pennies (List.foldl (\price acc -> acc + price) 0 (List.map (\(Pennies t) -> t) (List.map .price paymentData.selected_tickets)))
            in
            case paymentData.confirmationState of
                Nothing ->
                    div [ Attr.class "payment-main" ]
                        [ div [ Attr.class "payment-showing-info" ]
                            [ h3 [] [ text (movie.title ++ " at " ++ C.formatTime Time.utc showing.posix ++ " on " ++ C.formatDate (C.dateFromPosix Time.utc showing.posix)) ]
                            ]
                        , div [ Attr.class "payment-tickets" ]
                            [ div [] [ text (String.fromInt (List.length paymentData.selected_tickets) ++ "/" ++ String.fromInt (Set.size avail.selected) ++ " tickets selected") ]
                            , div [ Attr.class "ticket-buttons" ] (List.map viewTicket paymentData.ticket_types)
                            ]
                        , div [ Attr.class "payment-confirm" ]
                            --dense! sums and formats price of all currently selected tickets
                            [ div [] [ text (C.penniesToPricestring ticketsTotal) ]
                            , button
                                (if Set.size avail.selected == List.length paymentData.selected_tickets && List.length paymentData.selected_tickets > 0 then
                                    [ Html.Events.onClick (ConfirmTicketPayment paymentData.selected_tickets ticketsTotal) ]

                                 else
                                    []
                                )
                                [ text "Confirm" ]
                            ]
                        ]

                Just confirmed ->
                    if confirmed then
                        div []
                            [ h1 [ Attr.class "centered-heading" ] [ text "payment confirmed" ]
                            , img [ Attr.class "qr-code-image", Attr.src "../assets/demo/fake_qr.png" ] []
                            , p [ Attr.class "qr-code-subtext" ]
                                [ text ("showing for " ++ movie.title)
                                , br [] []
                                , text (C.formatTime Time.utc showing.posix)
                                , br [] []
                                , text (C.formatDate (C.dateFromPosix Time.utc showing.posix))
                                , br [] []
                                , text ("Seats: " ++ String.join ", " (List.map (\( a, b ) -> String.fromInt a ++ String.fromChar b) (Set.toList avail.selected)))
                                ]
                            ]

                    else
                        div [] [ text "payment denied. please go back and try again. if problem persists please contact owner" ]

        _ ->
            div [] [ text "payment data not present" ]


viewTicket : Ticket -> Html Msg
viewTicket ticket =
    div [ Attr.class "ticket-button" ]
        [ h5 [] [ text ticket.text ]
        , p [] [ text ticket.subtext ]
        , p [] [ text (C.penniesToPricestring ticket.price) ]
        , button [ Html.Events.onClick (TicketSelected ticket True) ] [ text "+" ]
        , button [ Html.Events.onClick (TicketSelected ticket False) ] [ text "-" ]
        ]


viewShowing : Showing -> Cinema -> Availability -> Html Msg
viewShowing showing cinema avail =
    let
        screen =
            case U.findById showing.screen_id cinema.screens of
                Just s ->
                    s

                Nothing ->
                    prettyEmptyScreen ()

        movie =
            case U.findById showing.movie_id cinema.movies of
                Just m ->
                    m

                Nothing ->
                    prettyEmptyMovie ()
    in
    div [ Attr.class "seats-main" ]
        [ div [ Attr.class "seats-title" ]
            [ h1 [] [ text movie.title ]
            , p [] [ text ("Screen " ++ String.fromInt screen.id ++ " at " ++ C.formatTime Time.utc showing.posix) ]
            ]
        , viewLayout avail screen.layout
        , div [ Attr.class "seats-info" ]
            [ div [ Attr.class "movie-sub-info" ]
                [ button [] [ text movie.age_rating ]
                , p [] [ text (String.fromInt movie.minutes ++ "m") ]
                ]
            , p [] [ text movie.description ]
            ]
        , div [ Attr.class "seats-confirmation" ]
            [ p [] [ text (String.fromInt (Set.size avail.selected) ++ " tickets. Seats: " ++ String.join ", " (List.map (\( a, b ) -> String.fromInt a ++ String.fromChar b) (Set.toList avail.selected))) ]
            , if Set.size avail.selected > 0 then
                a [ Attr.href "../payment/" ] [ text "Confirm" ]

              else
                div [] []
            ]

        --, viewLayout details.availability.data
        ]



-- string -> list char (rows) -\
--                               > list seats
-- string -> list char (rows) -/


viewLayout : Availability -> List Row -> Html Msg
viewLayout avail layout =
    div [ Attr.class "layout" ]
        [ h1 [] []
        , div [ Attr.class "layout-sub" ]
            (List.map (viewRow avail) layout)
        ]


viewRow : Availability -> Row -> Html Msg
viewRow avail row =
    div [ Attr.class "seat-row" ]
        (h3 [] [ text (String.fromChar row.id) ]
            :: List.map (viewSeat avail) row.seats
        )


viewSeat : Availability -> Seat -> Html Msg
viewSeat avail seat =
    let
        isSelected =
            Set.member (tupleSeat seat) avail.selected

        isUnavailable =
            Set.member (tupleSeat seat) avail.unavailable
    in
    if isSelected then
        button [ Attr.class "reserved-seat", Html.Events.onClick (SeatSelected seat avail) ] (viewSeatKind seat)

    else if isUnavailable then
        button [ Attr.class "unavailable-seat" ] (viewSeatKind seat)

    else
        button [ Attr.class "free-seat", Html.Events.onClick (SeatSelected seat avail) ] (viewSeatKind seat)


tupleSeat : Seat -> SeatId
tupleSeat seat =
    mSeatId seat.column seat.row



--SLIGHTLY more reasonable. if viewSeat fails, now at least NoSeat is shown as not having a seat number. still bad!


viewSeatKind : Seat -> List (Html msg)
viewSeatKind seat =
    case seat.kind of
        WheelchairSeat ->
            [ text (String.fromInt seat.column), text "♿" ]

        RegularSeat ->
            [ text (String.fromInt seat.column), text "💺" ]

        NoSeat ->
            []


{-| css plan:
movie card is split into 3 sections: top left, top right, and bottom
top left: image
top right: rating (button for now as placeholder graphic) and title
description directly under
bottom half: dedicated to showings
-}
viewMovieCard :
    Date
    -> Cinema
    -> Movie
    -> Html msg
viewMovieCard today cinema movie =
    div [ Attr.class "movie-card" ]
        [ div [ Attr.class "movie-image" ]
            [ img [ Attr.src movie.image_link ] [] ]
        , div [ Attr.class "movie-info" ]
            [ h2 [] [ text (movie.title ++ " (" ++ String.fromInt movie.release_year ++ ")") ]
            , div [ Attr.class "movie-sub-info" ]
                [ button [] [ text movie.age_rating ]
                , p [] [ text (String.fromInt movie.minutes ++ "m") ]
                ]
            , p [] [ text movie.description ]
            ]
        , viewMovieShowings today (List.filter (\s -> s.movie_id == movie.id) cinema.showings)

        --, a [ Attr.href movie.trailer_link ] [ text "trailer" ] --maybe not for simple start. prob img would be clickable for this anyway
        ]


viewMovieShowings : Date -> List Showing -> Html msg
viewMovieShowings today showings =
    div [ Attr.class "movie-showings" ]
        (List.map (viewDay showings today) (U.unique (List.map (\s -> C.dateFromPosix Time.utc s.posix) showings)))


viewDay : List Showing -> Date -> Date -> Html msg
viewDay showings today date =
    let
        dayShowings =
            List.filter (\s -> C.dateFromPosix Time.utc s.posix == date) showings
    in
    div [ Attr.class "day" ]
        [ h3 []
            [ text
                (if date == today then
                    "Today"

                 else
                    C.formatDate date
                )
            ]
        , div [ Attr.class "flag-showings" ]
            (List.map (viewFlag dayShowings) (List.sort (U.unique (List.map .flag dayShowings))))
        ]


viewFlag : List Showing -> String -> Html msg
viewFlag dayShowings flag =
    let
        groupShowings =
            List.filter (\s -> s.flag == flag) dayShowings
    in
    div [ Attr.class "flag-group" ]
        [ h5 [] [ text flag ]
        , div [ Attr.class "showings" ] (List.map viewMovieShowing groupShowings)
        ]


viewMovieShowing : Showing -> Html msg
viewMovieShowing showing =
    div [ Attr.class "showing" ]
        [ a [ Attr.class "button", Attr.class "showing-button", Attr.href ("/showing/" ++ String.fromInt showing.id) ]
            [ text
                (C.formatTime Time.utc showing.posix)
            ]
        ]
