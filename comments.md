//@PROD - check these before making site public in any capacity

1767261600 - 10:00
1767263400 - 10:30
1767270600 - 12:30
1767270600 - 13:00
1767277800 - 14:30
1767286800 - 17:00
1767290400 - 18:00






site just does a one time ask for all data right now.
valid showing flags [3D, BLIND, COLORBLIND] - can do a header with these i guess?

look into passing by id instead of by value?

make css much better for movie cards
expand json for fun
json nextId isnt implemented


minor things:
suppose it makes sense to add capability (eg. can do 3d)into layout/screen. but i dont really want to do that lol
but honestly the above wouldnt be too bad ^ as it can only be checked in json verifier

is it just me or did errors increase when i sorted json. maybe i do an [] check asp

ive kind of designed this json wrong. just switch to a db lol.

major things:
    more web page
    gui/tool to submit json via backend (prob not an admin page, but some graphical application on backend)?
        would have checks for overlapping movies with time to clean screens between 


final things (make debugging harder):
    remove times that have already gone by in website (?)

brain idea: simplify json (done) and make an admin page/ ui with the verifier included (makes adding times and stuff easy. could be fun)


personal notes:
30/10: implemented filtering showings by date and flag. originally frustrating as code quality was poor. now very happy with it and even moduled code a little in a way i like








future:
storing time as posix is ok.. but i think Y, M, D, H, M would be better? especially for a small project like this. maybe not?
