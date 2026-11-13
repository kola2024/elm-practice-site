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


minor things:
suppose it makes sense to add capability (eg. can do 3d)into layout/screen. but i dont really want to do that lol
but honestly the above wouldnt be too bad ^ as it can only be checked in json verifier

major things:
    if necessary, can put views into own files, separated by page.

CLEAN UP NEEDED
need a serious think about how avail is stored. can definetely rip layout and combine a few things into showing

WHAT IF: avail req arrives on new page? match id vs http id
fix off by one error in backend -> frontend

css:
    layout visual needs to shrink instead of wrap
    SVG for seat instead of buttons maybe?
        seats page
        center title
        dont shrink seats on wide or fix this somehow
        center confirmation


final things:
    site just does a one time ask for all data right now.
    frontend/src is exposed. this isnt really an issue but probably remove for final unless dont care.
    remove times that have already gone by in website (?)
    hardcoded timezone
    think about json editor/db  

MISSING FROM TYPES: REPRESENTATION OF seat state

personal notes:
30/10: implemented filtering showings by date and flag. originally frustrating as code quality was poor. now very happy with it and even moduled code a little in a way i like








future:
storing time as posix is ok.. but i think Y, M, D, H, M would be better? especially for a small project like this. maybe not?
