//@PROD - check these before making site public in any capacity

1767261600 - 10:00
1767263400 - 10:30
1767270600 - 12:30
1767270600 - 13:00
1767277800 - 14:30
1767286800 - 17:00
1767290400 - 18:00

tomrrow
1767351600 - 11:00
1767366000 - 15:00
1767382200 - 19:30



personal note: emojis in comments considered helpful .. use as many as possible

note: Now that ticket has ID, can change how tickets are parsed or processed or whaetevr

things i probably wont do:
        suppose it makes sense to add capability (eg. can do 3d)into layout/screen. but i dont really want to do that lol
        but honestly the above wouldnt be too bad ^ as it can only be checked in json verifier

    


big info for refactoring:
        if necessary, can put views into own files, separated by page.

        you can inline a record as a function argument! this is amazing for refactior. example:
                this:
                    viewSite : Route -> Model -> Cinema -> Remote Availability -> Html Msg
                turns to this:
                    viewSite : 
                    { route : Route
                    , model : Model
                    , cinema : Cinema
                    , rAvail : Remote Availability
                    } -> Html Msg

                and called like:
                    viewSite model.route model cinema model.availability
                vs:
                    viewSite 
                        { route = model.route
                        , model = model
                        , cinema = cinema
                        , rAvail = model.availability
                        }

                and accessed like:
                    viewSite route model cinema remoteAvail =
                        viewSomethingOrOther cinema (getAvailability remoteAvail)
                vs:
                    viewSite args = --args/config be excusable despite how vague it is
                        viewSomethingOrOther args.cinema (getAvailability args.rAvail)

        dicts to be used instead of list. (probably) O(1) over O(n). this.. doesnt really matter with such low amount of data so dont worry about it but just a thought for finale 

        crappy prettyEmpty fallback values that do not really trigger can be removed if ids are just resolved higher up.. the original reasoning why this wasnt done was that it clutters args.. but if inline record as function args is impld then this actually becomes so freaking easy 🫡

WHAT IF: avail req arrives on new page? match id vs http id

i forgot the purpose of the refetch button - may be a relic from og testing
there isnt really a need for seats as a set vs as a list.. really

constructors: in Types or in Main? maybe depending on how often used

look into local / session browser storage (for login?)

css:
    layout visual needs to shrink instead of wrap
    SVG for seat instead of buttons maybe?
        seats page
        center title
        dont shrink seats on wide or fix this somehow
        center confirmation
    feels weird when not zoomed in on desktop ratio. mobile is fine. guess its ok since its a mobile first? i wonder if can set default zxoom
    image below movie name in cards
    


minor error handling:
    when ticket selection page has 0/0 tickets, instead display empty error div
    age rating should just be a bordered div rather than a button

final things:
    site just does a one time ask for all data right now.
    frontend/src is exposed. this isnt really an issue but probably remove for final unless dont care.
    remove times that have already gone by in website (?)
    hardcoded timezone
    think about json editor

    AT END: make it so randomly http_return on backend randomly fails for testing purposes

future:
storing time as posix is ok.. but i think Y, M, D, H, M would be better? especially for a small project like this. maybe not?








old things:

    showings by flag is sorted wrong (3d -> unnamed rather than un -> 3d) [actuallu, its sorted by time i think, which is a little more tricky]
        amazingly and conviently, this was fully solved by List.sort