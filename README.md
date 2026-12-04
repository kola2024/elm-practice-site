build: 
- odin-http is not included in this repo. install: https://github.com/laytan/odin-http
( this is now deprecated as odin has http vendor lib now)
- windows, gitbash/ mingw64 used to build
- FRONTEND_ROOT string is enved so will need to add that

ive pretty much abandoned this as i finished all the functionality i was trying to accomplish and lost the will to refactor or improve

final notes:

- json is ok but a database is probably a much better idea
- elm use of switchcases is abhorrent; at the time i was unaware/disliked monadic chaining but this is clearly the better option
- additionally, i still use the horrific pattern of having placeholder values instead of resolving higher up, which i would in hindsight change.
- never refactored main into different page modules, but thats ok

opinions:

- overall, elm is very very good! im trying other fp langs but they arent quite so great so far
this may just be due to The Elm Architecture but im thinking its a little more than that. other fpls use a ton of overcomplex garbage but idk.
- its possible i overcomplicated a little; i doubt a more typical web thing would be so large
- elm makes making web stuff very nice  
- odin as always is perfect. its a shame because lack of issues is preventing me from trying other modern imperatives. 
