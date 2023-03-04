; WARNING! DO NOT MODIFY THIS FILE UNLESS YOU ARE 100% SURE!
; ******************** VPA Message Templates ********************
; ************** Copyright (c) Alex V. Ivlev, 1996 **************
; ************** Copyright (c) VPA-TEAM 2013 V3.66 **************
; ********** altered for UFO4VPA v2.23, (c) 1998-2002 ***********
; ********************* Code added by Quapla ********************
; ********* added NU compatibility by Quapla 2018 V3.78b ********

; *** VPA Data Transmission
Message Data
Check   1,[Sub Space Message]
Check   2,1,FROM
Check   3,1,TO
Check   [<<< VPA Data Transmission >>>]
Object  [OBJECT:],[OBJECT:]
Data    [DATA:],[DATA:]
End

; *** E-mail
Message E-Mail
Check   1,[Sub Space Message]
Check   2,1,FROM
Check   3,1,TO
Keep
End

; *** Anonymous E-mail
Message E-Mail
Check   1,[r000]
Keep
End

; *** Laying mines (d.s. or web) with miN code - must be before 'Laying mines'
Message EnemyMines
Check   1,[Sub Space Message]
Check   3,1,From
Check   [We have converted our]
Check   [They are]
ID      [ID#],[ID#]
Owner   [They are],[They are]
X       [at (],[at (]
Y       [at (],[,,]
Mines   [mine units],1
Web     [torpedoes into],[torpedoes into]
End

; *** Laying mines (d.s. or web)
Message OwnMines
Check   1,[Sub Space Message]
Check   3,1,From
Check   [We have converted our]
ID      [ID#],[ID#]
X       [at (],[at (]
Y       [at (],[,,]
Mines   [mine units],1
Web     [torpedoes into],[torpedoes into]
End

; *** Gathering mines - must be defined before 'scanning own mines'
Message GatherMines
Check   1,[Sub Space Message]
Check   3,1,From
Check   [We are scanning our mines]
Check   [gathered up]
ID      [ID Number],[:]
X       [at (],[at (]
Y       [at (],[,,]
Mines   [contains],[contains]
Gather  [gathered up],[gathered up]
End

; *** Gathering mines - must be defined before 'scanning own mines' #NU
; *** Done in UTILx.DAT #C2NG.pl -> Ignore Message
;Message GatherMines
;Check   1,[Mine Sweep]
;Check   [scooped up]
;ID      [minefield #],[#]
;X       [ (],[(]
;Y       [ (],[,,]
;Mines   [units],1
;Gather  [into],[into]
;End

; *** Scanning own web mines - must be defined before 'scanning own d.s.mines'
Message OwnMines
Check   1,[Sub Space Message]
Check   3,1,From
Check   [We are scanning our mines]
Check   [It is a web style mine field]
ID      [ID Number],[:]
X       [at (],[at (]
Y       [at (],[,,]
Mines   [contains],[contains]
Web     [It is a],[It is a]
End

; *** Scanning own deep space mines #NU
; *** Done in UTILx.DAT #C2NG.pl -> Ignore Message
Message Common
Check   1,[Mine Scan]
Check   3,1,[From]
Check   4,1,[ID]
Check   [We are scanning our mines]
;ID      [ID Number],[:]
;X       [at (],[at (]
;Y       7,1
;Mines   [contains],[contains]
;Web     1,1
End


; *** Scanning own deep space mines
Message OwnMines
Check   1,[Sub Space Message]
Check   3,1,From
Check   [We are scanning our mines]
ID      [ID Number],[:]
X       [at (],[at (]
Y       [at (],[,,]
Mines   [contains],[contains]
Web     1,1
End

; *** Scanning enemy mines from the outside 
; (needed for web mine detection, must be before scanning inside messages
; Removed for UFOVPA V2.21
;Message EnemyMinesOutside
;Check   1,[Sub Space Message]
;Check   3,1,From
;Check   [Enemy Mine field detected]
;Check   8,[light years]
;Check   13,[We must be]
;ID      [ID Number],[:]
;Owner   [They are],[They are]
;X       [AT (],[AT (]
;Y       [AT (],[,,]
;Dist    8,[We are]
;SweepDist [We must be],[We must be]
;Mines   [mines remain],1
;Web     [They are],[style]
;End

; *** Scanning enemy mines from the outside  #NU
; (needed for web mine detection, must be before scanning inside messages
; now done in Utilx.dat
;Message EnemyMinesOutside
;Check   1,[Mine Scan]
;Check   3,1,From
;Check   [Enemy Mine]
;Check   [outside]
;ID      [Number],[:]
;Owner   [They are],[They are]
;X       [AT: (],[AT: (]
;Y       [AT: (],[,,]
;Dist    [light years from],[We are]
;SweepDist [We must be],[We must be]
;Mines   [mines remain],1
;Web     [They are],[style]
;End

; *** Scanning enemy mines from the inside with beams
; (needed for web mine detection, must be before scanning inside messages)
;Message EnemyMinesInside
;Check   1,[Sub Space Message]
;Check   3,1,From
;Check   [Enemy Mine field detected]
;Check   [mines have been destroyed]
;ID      [ID Number],[:]
;Owner   [They are],[They are]
;X       [AT (],[AT (]
;Y       [AT (],[,,]
;MinesDest [mines have been destroyed],1
;Mines   [mines remain],1
;Web     [They are],[style]
;End

; *** Scanning enemy mines from the inside with beams #NU
; (needed for web mine detection, must be before scanning inside messages)
; now done in Utilx.dat
;Message EnemyMinesInside
;Check   1,[MineSweep]
;Check   3,1,From
;Check   [Enemy Mine]
;Check   [mines have been destroyed]
;ID      [number],[:]
;Owner   [They are],[They are]
;X       [AT: (],[AT: (]
;Y       [AT: (],[,,]
;MinesDest [mines have been destroyed],1
;Mines   [mines remain],1
;Web     [They are],[style]
;End

; *** Scanning rest of enemy mines (from the inside without beams)
Message EnemyMines
Check   1,[Sub Space Message]
Check   3,1,From
Check   [Enemy Mine field detected]
ID      [ID Number],[:]
Owner   [They are],[They are]
X       [AT (],[AT (]
Y       [AT (],[,,]
Mines   [mines remain],1
Web     [They are],[style]
End

; *** Scanning rest of enemy mines (from the inside without beams) #NU TODO...
;Message EnemyMines
;Check   1,[Mine Scan]
;Check   3,1,From
;Check   [style]
;ID      [ID#],[#]
;Owner   [They are],[They are]
;X       [AT: (],[AT: (]
;Y       [AT: (],[,,]
;Mines   [these mines. ],1
;Web     [They are],[style]
;End

; *** Sensor sweep #NU
Message SensorSweep
Check   1,[SENSOR SWEEP]
Check   8,[ID#]
ID      8,[ID#],[ID#]
Owner   [to be],[to be]
Activity [industrial],[shows]
End

; *** Wormholes Portal NU
Message Marker
Check   1,[SENSOR SWEEP]
Check   6,[Portal]
;X       [Location: (],[Location: (]
;Y       [Location: (],[,,]
X       10, [(]
Y       10, [,,]
Keep    Square 13
End


; *** Sensor sweep
Message SensorSweep
Check   1,[SENSOR SWEEP]
ID      [ID#],[ID#]
Owner   [style],[>>>]
Activity [industrial],1,[industrial]
End

; *** Exploration on enemy planet #NU 
Message Exploration
Check   1,[Ship Message]
Check   [There are enemy colonists]
Check   [part of the]
Planet  [At:],[At:]
Owner   [part of],[part of the]
Climate [Temp:],[Temp:]
Clans   [that there are],[are]
End

; *** Exploration on enemy planet
Message Exploration
Check   1,[Sub Space Message]
Check   [There are enemy colonists]
Check   [part of the]
Planet  [At:],[At:]
Owner   [race],1
Climate [Temp:],[Temp:]
Clans   [enemy clans],1
End

; *** Exploration on unowned planet #NU 
Message ExNU
Check   1,[Ship Message]
Check   [There are no enemy]
Planet  [At:],[At:]
Climate [Temp:],[Temp:]
End

; *** Dark Sense
Message DarkSense
Check   2,1,(using the dark sense)
ID      [ID#],[ID#]
Owner   [there are],[are]
N       [N: ],[N:]
T       [ T: ],[T:]
D       [ D: ],[D:]
M       [ M: ],[M:]
Funds   [Megacredits],[:]
End

; *** Super Spy
Message SuperSpy
Check   1,[Sub Space Message]
Check   [The planetary friendly code is]
Planet  [At:],[At:]
Mines   [mineral mines],1
Factories [factories],1
Defenses [defense outposts],1
FCode   [friendly code],[:]
N       [N: ],[N:]
T       [ T: ],[T:]
D       [ D: ],[D:]
M       [ M: ],[M:]
Funds   [The planet has],[has]
Supplies [Supplies :],[:]
End

; *** Ion storm
Message IonStorm
Check   1,[ION Advisory]
Check   2,[Station]
X       [At:],[(]
Y       [At:],[,,]
Radius  [Radius  :],[:]
Voltage [Voltage :],[:]
Heading [Heading :],[:]
Warp    [Speed   :],[Warp]
Grow    [System is],[is]
Keep    Rhombe 11
End

; *** Wormhole
Message Wormhole
Check   1,[Sub Space Message]
Check   3,1,From
Check   [Our scanners detected a wormhole]
; added for UFO4VPA 2.21
Check   [appears to be]
Id      [(ID #],[ID #],[)]
X       [at location],[location]
Y       [at location],[,,]
Mass    [in size],[is],[KT]
Stable  [appears to be],[appears to be]
End

; *** Mine fields exploding
; removed for for UFO4VPA 2.21
;Message MineExplosion
;Check   1,[Long Range Sensors]
;Check   2,1,Mine fields exploding
;X       [Between (],[(]
;Y       [Between (],[,,]
;X2      [and (],[(]
;Y2      [and (],[,,]
;Mines   [explosions detected],1
;End

; *** Ship explosion in battle - must be defined before distress calls
Message Explosion
Check   1,[Long Range Sensors]
Check   2,1,Distress call and explosion
X       [(],[(]
Y       [(],[,,]
Name    6,1
Keep    Cross 13
End

; *** Ship explosion in battle - must be defined before distress calls #NU
Message Explosion
Check   1,[Explosion]
Check   3,[Long Range Sensors]
X       [(],[(]
Y       [(],[,,]
Name    7,1
Keep    Cross 13
End

; *** Distress call from us (mine hit, Glory Device hit)
Message Marker
Check   1,[DISTRESS CALL!]
Check   [(],[,,]
X       [(],[(]
Y       [(],[,,]
Keep    Cross 13
End

; *** Distress call from us (Glory Device hit) #NU
Message Marker
Check   6,[DISTRESS CALL]
Check   [(],[,,]
X       [(],[(]
Y       [(],[,,]
Keep    Cross 13
End

; *** Distress call from us (mine hit) #NU
Message Marker
Check   1,[DISTRESS CALL]
Check   [(],[,,]
X       [(],[(]
Y       [(],[,,]
Keep    Cross 13
End

; *** Distress call from enemy (mine hit, Glory Device hit)
Message Marker
Check   1,[MESSAGE FROM ENEMY]
Check   [(],[,,]
X       [(],[(]
Y       [(],[,,]
Keep    Cross 13
End


; *** Distress call from enemy (mine hit, Glory Device hit) #NU Glory
Message Marker
Check   1,[MESSAGE FROM ENEMY]
Check   [(],[,,]
X       [(],[(]
Y       [(],[,,]
Keep    Cross 13
End

; *** Distress Call (ground attack,overpopulation,climate new at V3.66)
Message DistressCall
Check   1,[DISTRESS CALL]
Check   5,[massacred]
Planet  4,1
Owner   6,1
Keep    Flag 12
End

; *** Distress Call (ground attack,overpopulation,climate new at V3.66) #NU
Message DistressCall
Check   1,[combat]
Check   7,[massacred]
Planet  6,[ on]
Owner   8,1
Keep    Flag 12
End


; *** Distress call from us (ground attack,overpopulation,climate) #NU
Message Common
Check   1,[Planetside Message]
Keep    Flag 12
End

; *** Distress call from enemy (ground attack,overpopulation,climate)
Message Common
Check   2,[Distress Call]
Keep    Flag 12
End

; *** Planetary riot/civil war
Message Common
Check   1,[NEWS FLASH:]
Keep    Flag 12
End

; *** Planetary riot/civil war #NU
Message Common
Check   [NEWS FLASH:]
Keep    Flag 12
End

; *** Rebel Ground Attack on our planet
Message Common
Check   1,[PLANETARY MESSAGE]
Check   [has landed saboteurs]
Keep    Flag 12
End

; *** Rebel Ground Attack on enemy planet
Message Common
Check   2,[PLANETARY MESSAGE]
Check   [has landed saboteurs]
Keep    Flag 12
End

; *** Fascist plunder on enemy planet
Message Pillage
Check   2,[PLANETARY MESSAGE]
Check   [is plundering]
Check   [Natives]
ID      [Planet ID#],[:]
NClans  [Natives],[:]
Keep    Flag 12
End

; *** Fascist plunder on enemy planet #NU
Message Pillage
Check   1,[Intercepted Message]
Check   [is plundering]
Check   [remaining]
ID      [ID#],[#]
NClans  [remaining],[:]
Keep    Flag 12
End

; *** Fascist plunder on our planet
Message Common
Check   1,[PLANETARY MESSAGE]
Check   [is plundering]
Keep    Flag 12
End

; *** Fascist plunder on our planet #NU
Message Common
Check   1,[Intercepted Message]
Check   [is plundering]
Keep    Flag 12
End


; *** Glory Device explosion
Message Marker
Check   1,[Glory Device]
Check   [has exploded]
X       [(],[(]
Y       [(],[,,]
Keep    Cross 13
End

; *** Glory Device explosion #NU
Message Marker
Check   1,[Fleet Message]
Check   [and exploded]
X       [(],[(]
Y       [(],[,,]
Keep    Cross 13
End

; *** Battle: our ship destroyed
Message Battle
Check   1,[Fleet Message]
Check   4,1,Has been destroyed by the
X       [(],[(]
Y       [(],[,,]
ID1     3,[ID #]
ID2     5,[ID #]
Keep    Cross 13
End

; *** Battle: our ship destroyed #NU
Message Battle
Check   1,[Combat]
Check   [has been destroyed]
X       [(],[(]
Y       [(],[,,]
ID2     [has been destroyed],[ID#]
ID1     [under the],[ID#]
Keep    Cross 13
End

; *** Battle: enemy ship destroyed
Message Battle
Check   1,[Fleet Message]
Check   4,1,has destroyed the
X       [(],[(]
Y       [(],[,,]
ID1     3,[ID #]
ID2     6,[ID #]
Keep    Cross 13
End

; *** Battle: enemy ship destroyed #NU
Message Battle
Check   1,[Combat]
Check   [has destroyed]
X       [(],[(]
Y       [(],[,,]
ID2     [has destroyed],[ID#]
ID1     [under the],[ID#]
Keep    Cross 13
End


; *** Battle: our ship captured
Message Battle
Check   1,[Fleet Message]
Check   4,1,Has been captured by
X       [(],[(]
Y       [(],[,,]
ID1     3,[ID #]
ID2     6,[ID #]
Keep    Flag 14
End

; *** Battle: enemy ship captured
Message Battle
Check   1,[Fleet Message]
Check   4,1,has captured the
X       [(],[(]
Y       [(],[,,]
ID1     3,[ID #]
ID2     6,[ID #]
Keep    Flag 15
End

; *** Battle: enemy ship captured #NU
Message Battle
Check   1,[Combat]
Check   [has captured the]
Check   [ship]
X       [(],[(]
Y       [(],[,,]
ID1     [has captured the],[ID#]
ID2     [formerly],[ID#]
Keep    Flag 15
End

; *** Battle: enemy ship captured #NU
Message Battle
Check   1,[Combat]
Check   6,[captured]
Check   6,[ship]
X       [(],[(]
Y       [(],[,,]
ID2     6,[ID#]
ID1     8,[ID#]
Keep    Flag 15
End

; *** Battle: no result
Message Battle
Check   1,[Fleet Message]
Check   4,1,Has engaged an enemy
X       [(],[(]
Y       [(],[,,]
ID1     3,[ID #]
ID2     7,[ID #]
Keep    Cross 13
End

; *** PHOST message
; *** Battle: enemy ship captured by our planet
Message Battle
Check   1,[Planetary Message]
Check   5,1,has captured the
X       [(],[(]
Y       [(],[,,]
ID1     7,[ID #]
ID2     4,[ID #]
Keep    Flag 15
End

; *** Battle with planet: our ship destroyed
Message PlanetBattle
Check   1,[Fleet Message]
Check   4,1,has been destroyed by
Check   5,1,the defense systems on
Name1   3,1
Name2   6,1
Keep    Cross 13
End

; *** Battle with planet: enemy ship destroyed
Message PlanetBattle
Check   1,[Fleet Message]
Check   3,1,The defense systems on
Check   5,1,have destroyed the
Name1   7,1,[.]
Name2   4,1
Keep    Cross 13
End

; *** Battle with planet: enemy ship won
Message PlanetBattle
Check   1,[Sub Space Message]
Check   4,1,Has been taken over by the
Name1   6,1,[.]
Name2   3,1
Keep    Flag 14
End

; *** Battle with planet: enemy ship won #NU
Message PlanetBattle
Check   1,[Combat]
Check   [Planet]
Check   [has been captured]
; Planet
Name2   7,1
; Ship
Name1   5,1
Keep    Flag 14
End

; *** Battle with planet: our ship won
Message PlanetBattle
Check   1,[Fleet Message]
Check   4,1,has taken over the
Name1   3,[The]
Name2   6,1,[.]
Keep    Flag 15
End

; *** Battle with planet: our ship won #NU still TODO
Message PlanetBattle
Check   1,[Combat]
Check   [has captured]
Check   [planet]
; Planet
Name2   7,1
; Ship
Name1   5,1
Keep    Flag 15
End

; *** HOST 3.15 message
; *** Battle with planet: enemy ship won
Message PlanetBattle
Check   1,[Fleet Message]
Check   4,1,Has been taken over by the
Name1   6,1,[.]
Name2   3,1
Keep    Flag 14
End

; *** Ship surrender to enemy starbase
Message Surrender
Check   1,[SUBSPACE MESSAGE]
Check   [has surrendered to]
Planet  7,1
Owner   [starbase],[the]
Keep    Flag 14
End

; *** Starbase built
Message Common
Check    1,[Space Dock Message]
Check    [A new starbase]
Keep    
End

; *** Ship built on Base #NU 
Message SpaceDock
Check    1,[Space Dock Message]
Check    4,[ID#]
Check    [A new],[new]
Planet   3,[From:]
ShipName 6,[A new]
Keep    
End

; *** Ship built on Base
Message SpaceDock
Check    1,[Space Dock Message]
Check    [A new],[new]
ShipName 3,[A new]
Planet   5,[at]
Keep    
End


; *** Boarding party: enemy ship captured
Message Common
Check   1,[Boarding Party!]
Check   [We have boarded]
Keep    Flag 15
End

; *** Boarding party: our ship captured
Message Common
Check   1,[Boarding Party!]
Check   [We have been boarded!]
Keep    Flag 14
End

; *** Ship lost fuel in web mines
Message Common
Check   1,[Scanner Report]
Check   [is out of fuel and energy]
Keep    Flag 7
End

; *** Ship lost fuel in web mines  *NU*
Message Common
Check   3,[Scanner Report]
Check   [is out of fuel and energy]
Keep    Flag 7
End

; *** New natives
Message Common
Check   1,[Planetary Message]
Check   [Native life has been]
Keep    Flag 10
End

; *** Giant meteor (not our planet)
Message Common
Check   1,[Deep Space Scanner Report]
Check   2,1,We have detected a massive
Keep    Flag 10
End

; *** Giant meteor (our planet)
Message Common
Check   1,[Planetary Subspace Message]
Check   [MASSIVE METEOR IMPACT!!!]
Keep    Flag 10
End

; *** Spies detected
Message Common
Check   1,[Planetary Message]
Check   [spies on the planet]
Keep    Circle 12
End

; *** Bio scanner
Message BioScanner
Check   1,[BIO SCANNER]
ID      [Planet ID#],[ID#]
NRace   5,1
Natives 9,1
Climate [Climate],[=]
End

; *** Bio scanner no life forms #NU
;Message BioScanner
;Check   1,[BIO SCAN]
;Check   6,[no life]
;ID      7,[ID#]
;NRace   6,[show]
;Natives 8,[show]
;Climate [Climate],[=]
;End

; *** Bio scanner #NU
Message BioScanner
Check   1,[BIO SCAN]
ID      [.],[ID#]
NRace   [scanners],[show]
Natives [lifeforms],[show]
Climate [Climate],[=]
End

; *** Cloak failure (PHOST)
Message Common
Check   1,[Cloak Failure]
Keep    Flag 12
End

; *** HCONFIG message
Message HConfig1
Check   1,[Message from your Host]
Check   [I have set the following:]
Mines   [Antiship space mines],[mines]
Alchemy [Alchemy ships],[ships]
ColFB   14,[Build fighters in space]
RobFB   15,[Build fighters in space]
End

; *** HCONFIG message
Message HConfig2
Check   1,[Message from your Host]
Check   [Ground Attack Kill Ratio]
Hiss    [hiss mission],[mission]
RGA     [ ground attack],[ ground attack]
SuperRefit [super refit],[refit]
Webs    [Web mines],[mines]
End

; *** HCONFIG message
Message HConfig3
Check   1,[Message from your Host]
Check   [Cloak fuel burn]
CloakFB [Cloak fuel burn],[kt]
AssRate [Assimilation rate],[rate]
End

; *** HCONFIG message
Message HConfig4
Check   1,[Message from your Host]
Check   2,2,Free Fighters
FreeFighters    3,1
Check   [max mine radius]
StructDecay [structure decay],[decay]
WebDecay [web mine decay],[decay]
;MineDecay 15,[decay]
MineDecay 14,[decay]
End

; *** HCONFIG message
Message HConfig5
Check   1,[Message from your Host]
Check   2,2,Mining rates
MinRate 3,1
EatSupplies [Eat supplies?],[supplies?]
DetectMine [Detect mine range],[range]
NoFuelMove [0 Fuel ships move?],[move?]
End

; *** HCONFIG message
Message HConfig6
Check   1,[Message from your Host]
Check   2,2,Tax rates
TaxRate 3,1
ESBonus [Engine-Shield bonus],[bonus]
ESRate  [E-S Bonus rate],[rate]
End

; *** HCONFIG message
Message HConfig7
Check   1,[Message from your Host]
Check   [Crew Bonus]
FedCrew [Crew Bonus],[Bonus]
HissEffect    [Hiss effect per ship],[ship]
SweepRate     [Mine Sweep Rate],[Rate]
WebSweepRate  [Web Sweep Rate],[Rate]
SweepRange    [Mine Sweep Range],[Range]
WebSweepRange [Web Sweep Range],[Range]
Terraformers  [Science Missions],[Missions]
CPDamage      [Cloak Prevent Damage],[Damage]
End

; *** HCONFIG message
Message HConfig8
Check   1,[Message from your Host]
Check   [Gravity wells]
Gravity [Gravity wells],[wells]
OneEngTow  [One engine ships tow],[tow]
HyperDrive [Hyper drive ships],[ships]
CDR [Climate Death Rate],[Rate]
CrystalDesert [Crystal desert advant],[advant]
ClimateLimits [Climate limits pop],[pop]
End

; *** HCONFIG message
Message   HConfig9
Check     1,[Message from your Host]
Check     [Max income per planet]
MaxIncome [Max income per planet],[planet]
Cloning   [Ship cloning],[cloning]
Gambling  [Gambling],[Gambling]
Chunnel   [Chunnel],[Chunnel]
GloryDevice [Glory Device],[Device]
AntiCloak [anti-cloak],[anti-cloak]
Assault   [Imperial Assault],[Assault]
End

; *** HCONFIG message
Message   HConfig10
Check     1,[Message from your Host]
Check     [Aries makes fuel]
RamScoop  [Cobol fuel per LY],[LY]
AdvRefinery [Aries makes fuel],[fuel]
Bioscanners [Bioscanners],[Bioscanners]
VPAExtra        [VPA Extra Features],[Features]
End

; *** Priority Points
Message PBP
Check   1,[Priority Points]
Check   2,[Ship Build Queue]
PBP     3,1
Keep
End

; *** REF Score
Message Common
Check   1,[Message From Referee]
Keep
End

; *** PHOST Alliance Message
Message Common
Check   1,[Alliance Status Report]
Keep
End

; *** PHOST Build Queue Report
Message Common
Check   1,[Build Queue Status Report]
Keep
End

; *** PHOST Activity Level Report
Message Common
Check   1,[Activity Level Report]
Keep
End

; *** AutoScore
Message Common
Check   1,[AutoTroll Report]
Check   2,[AutoScore]
Keep
End

; *********************************************************
; ************* NEW DEFINITIONS FOR UFO4VPA ***************
; ********************* begin here ************************

; *** Scanning own destroyed minefield - must be defined before 'scanning own mines'
Message GatherMines
Check   1,[MINEFIELD DATA]
Check   3,[Scanned our own]
Check   5,[It's a swept]
ID      [Minefield-ID],[:]
X       [at (],[at (]
Y       [at (],[,,]
Mines   [Radius :],[Radius :]
Gather  [contains],[contains]  
End

; *** Scanning own web mines
Message OwnMines
Check   1,[MINEFIELD DATA]
Check   3,[Scanned our own]
Check   5,[It's a WEB]
ID      [Minefield-ID],[:]
X       [at (],[at (]
Y       [at (],[,,]
Mines   [contains],[contains]
Web     [It's a],[It's a]
End

; *** Scanning own deep space mines
Message OwnMines
Check   1,[MINEFIELD DATA]
Check   3,[Scanned our own]
Check   5,[It's a deep space]
ID      [Minefield-ID],[:]
X       [at (],[at (]
Y       [at (],[,,]
Mines   [contains],[contains]
Web     1,1
End

; *** Scanning enemy mines
Message EnemyMines
Check   1,[MINEFIELD DATA]
Check   4,[They are]
ID      [Minefield-ID],[:]
Owner   [They are],[They are]
X       [at (],[at (]
Y       [at (],[,,]
Mines   [contains],[contains]
Web     [It's a],[It's a]
End

; *** Scanning minefield activity messages
Message Common
Check   1,[MINEFIELD DATA]
Check   4,[in size]
Keep
End

; *** Scanning minefield scan failure messages
Message Common
Check   1,[MINEFIELD DATA]
Check   5,[are matching]
Keep    Flag 14
End

; *** Scanning for mine explosions
Message Marker
Check   1,[Long Range]
Check   3,[Minefield Explosion]
X       4,[(]
Y       4,[,,]
Keep    Rhombe 5
End

; *** Scanning for mine explosions #NU
Message Marker
Check   1,[Mine Sweep]
Check   6,[minefield detonations]
X       7,[(]
Y       7,[,,]
Keep    Rhombe 5
End

; *** Battle with planet: no result
Message PlanetBattle
Check   1,[Fleet Message]
Check   4,1,Has been attacked
Name1   6,[starship],[.]
Name2   3,1
Keep    Flag 14
End

; *** native overtaxing
Message Common
Check   1,[Sub Space]
Check   5,[Natives are hiding]
Check   7,[overworked]
Keep    Flag 12
End

; *** colonist overtaxing
Message Common
Check   1,[Sub Space]
Check   5,[Colonists are dieing]
Check   6,[overworked]
Keep    Flag 12
End

; *** enemy ship uses transporters
Message Common
Check   1,[Planetary Message]
Check   5,[is using transporters]
Check   6,[to beam down]
Keep    Flag 15
End

; *** we have defeated enemy colonists
Message Common
Check   1,[Planetside Message]
Check   3,[The colonists on]
Check   5,[have defeated]
Keep    Flag 15
End

; *** we have defeated enemy colonists #NU
Message Common
Check   1,[Combat]
Check   [The colonists on]
Check   [have defeated]
Keep    Flag 15
End


; *** Scanning cloaking shields
Message Common
Check   1,[Cloaking Shield]
Check   4,[Planetary cloaking]
Check   5,[on and stable]
Keep    Circle 10
End
; *** Scanning viral fields
Message Marker
Check   1,[UFO DATA]
Check   4,[Cybernaut Viral]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Rhombe 9
End

; *** Scanning Asteroids
Message Marker
Check   1,[UFO DATA]
Check   4,[Asteroid]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Rhombe 7
End

; *** Scanning Asteroid waypoint
Message Marker
Check   1,[UFO WAYPOINT DATA]
Check   4,[Asteroid]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Rhombe 8
End

; *** Asteroid Impact
Message Common
Check   1,[ASTEROIDS]
Check   3,[Asteroid #]
Check   4,[on planet #]
Keep    Flag 10
End

; *** FC change, ships decloaked,
; *** must come before simple FC change
Message Common
Check   1,[Spy Report]
Check   5,[changed the planetary]
Check   8,[Enemy defense outposts]
Keep    Flag 12
End

; *** FC change
Message Common
Check   1,[Spy Report]
Check   5,[changed the planetary]
Keep    Flag 14
End

; *** Used Beacon
Message Common
Check   1,[BEACON USED]
Check   6,[received the signal]
Check   7,[created minefield]
Keep    Flag 14
End

; *** Scanning Deep Space Missiles
Message Marker
Check   1,[UFO DATA]
Check   4,[Deep Space Missile]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Cross 14
End

; *** Scanning Antimatter Missiles
Message Marker
Check   1,[UFO DATA]
Check   4,[Antimatter Missile]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Cross 12
End

; *** Scanning Missile waypoint
Message Marker
Check   1,[UFO WAYPOINT DATA]
Check   4,[Missile]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Cross 8
End

; *** Scanning Interdicition Fields
Message Marker
Check   1,[UFO DATA]
Check   4,[Interdiction Field]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Rhombe 15
End

; *** Deep Space Bases
Message Marker
Check   1,[UFO DATA]
Check   4,[Deep Space Base]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Square 7
End

; *** ground combat against tanks/combots
Message Common
Check   1,[GROUND COMBAT]
Check   7,[on the surface of]
Keep    Flag 14
End

; *** Sub Space Anomalies, Ahost add-on
Message Marker
Check   1,[UFO DATA]
Check   4,[Sub Space Anomally]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Rhombe 6
End

; *** Sub Space Anomalies, Anomaly add-on (by Dennis Weise)
Message Marker
Check   1,[UFO DATA]
Check   4,[Subspace Anomaly]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Rhombe 6
End

; *** Scanning Cryo-Load
Message Common
Check   1,[Cryo-Load]
Check   2,[FROM:]
Keep    Circle 14
End

; *** Scanning Cryo-Hold
Message Common
Check   1,[Cryo-Hold]
Check   2,[FROM:]
Keep    Circle 14
End

; *** Scanning new Tanks/ComBots
Message Common
Check   1,[NEW HARDWARE]
Check   4,[We have built a new]
Keep    Flag 8
End

; *** Scanning new Satellites
Message Common
Check   1,[Orbital Defense]
Check   4,[We have built one]
Keep    Flag 8
End

; *** Scanning Satellite Status
Message Common
Check   1,[STATUS REPORT]
Check   5,[orbiting the planet]
Keep    Flag 8
End

; *** Scanning activated Satellites
Message Common
Check   1,[Orbital Defense]
Check   4,[We have activated]
Keep    Flag 7
End

; *** Our ship damaged by Satellites
Message Common
Check   1,[Satellites Alert]
Check   4,[Our ship is hit by the]
Check   5,[enemy Defense]
Keep    Cross 13
End

; *** Scanning Quadbenium Status
Message Common
Check   1,[ASTEROIDS]
Check   4,[Currently]
Check   5,[remaining]
Keep    Circle 7
End

; *** Scanning new Ahost Buildings
Message Common
Check   2,[From planet]
Check   3,[Building:]
Keep    Flag 1
End

; *** Scanning new ABhost Buildings
Message Common
Check   1,[Planetary Status]
Check   3,[constructed]
Keep    Flag 1
End

; *** We have destroyed Deep Space Base
Message Marker
Check   1,[DEEP SPACE BASE]
Check   4,[beam weapon]
Check   5,[destroyed a]
X       [at],[at]
Y       [at],[:]
Keep    Flag 15
End

; *** Got Planet
Message Common
Check   1,[Planet Message]
Check   3,[From Planet]
Check   4,[We have received control]
Keep    Flag 15
End

; *** Give Planet
Message Common
Check   1,[GOVERNMENT CHANGE]
Check   4,[Planetary officials]
Check   5,[have relinquished]
Keep    Flag 15
End

; *** successful Starbase Attack
Message Common
Check   1,[STARBASE ATTACK]
Check   4,[As the last]
Check   9,[base is destroyed]
Keep    Flag 15
End

; *** failed Starbase Attack
Message Common
Check   1,[STARBASE ATTACK]
Check   [the attack is failing!]
Keep    Flag 14
End

; *** Starbase Attack (aggressor)
Message Common
Check   1,[STARBASE ATTACK]
Check   [fighters are joining the]
Keep    Circle 15
End

; *** Starbase Attack (defender)
Message Common
Check   1,[STARBASE ATTACK]
Check   5,[assaulted our starbase]
Keep    Flag 12
End
; *** Unsuccessful Tow
Message Common
Check   1,[Sub Space]
Check   5,[our tractor beam was]
Keep    Flag 14
End

; *** Ion Control failed
Message Common
Check   1,[ION CONTROL]
Check   3,[Number:]
Check   5,[Our attempt]
Keep    Flag 14
End

; *** Deep Space Missile Launch
Message Common
Check   1,[Missile Report]
Check   5,[launched a long-range]
Check   6,[missile at]
Keep    Flag 14
End

; *** own Deep Space Missile Course
Message Common
Check   1,[MISSILE SUBSPACE]
Check   3,[is reporting]
Check   4,[course steady to]
Keep    Flag 14
End

; *** enemy/allied Deep Space Missile Course
Message Common
Check   1,[Deep Space Sensors]
Check   4,[detected a missile]
Check   5,[toward planet]
Keep    Flag 14
End

; *** Deep Space Missile Explosion
Message Common
Check   1,[MISSILE]
Check   3,[Long-range Missile]
Check   [defenses on]
Keep    Flag 12
End

; *** enemy/allied Antimatter Launch
Message Common
Check   1,[ANTIMATTER LAUNCH]
Check   4,[our spies]
Check   6,[Antimatter DoomsDay]
Keep    Flag 12
End

; *** own Antimatter Building & Launch
Message Common
Check   1,[ANTIMATTER LAUNCH]
Check   4,[We are]
Check   5,[Antimatter DoomsDay]
Keep    Flag 13
End

; *** enemy/allied Antimatter Course
Message Common
Check   1,[ANTIMATTER MISSILE]
Check   4,[We have detected]
Check   5,[Missile on course]
Keep    Flag 12
End

; *** own Antimatter Course
Message Common
Check   1,[ANTIMATTER MISSILE]
Check   4,[course steady to]
Check   7,[are in effect]
Keep    Flag 13
End

; *** Antimatter Missile Explosion
Message Common
Check   1,[ANTIMATTER EXPLOSION]
Check   4,[cataclysmic]
Check   5,[antimatter explosion on the]
Keep    Flag 4
End

; *** Ship hit by Antimatter Missile
Message Common
Check   1,[ANTIMATTER EXPLOSION]
Check   5,[ship is damaged]
Check   6,[shock waves eminating]
Keep    Cross 13
End

; *** Hit by Honour Device
Message Common
Check   1,[HONOR DEVICE]
Check   6,[captured from race]
Check   7,[We are hit]
Keep    Cross 13
End

; *** ship affected by heavy ion storm
Message Common
Check   1,[ION Advisory]
Check   4,[Heavy Ion Storm]
Keep    Flag 14
End

; *** alternative planet waypoint
Message Marker
Check   1,[ION Advisory]
Check   8,[calculated new waypoint]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Circle 8
End

; *** Ion storm forecast >= 'dangerous'
Message Marker
Check   1,[ ION ]
Check   2,[Ion Weather Bureau]
Check   [Voltage,,]
Check   [DANGEROUS]
X       [: (],[(]
Y       [: (],[,,]
Keep    Rhombe 12
End

; *** Ion storm forecast 'strong'
Message Marker
Check   1,[ ION ]
Check   2,[Ion Weather Bureau]
Check   [Voltage,,]
Check   [strong]
X       [: (],[(]
Y       [: (],[,,]
Keep    Rhombe 11
End

; *** Ion storm forecast 'moderate'
Message Marker
Check   1,[ ION ]
Check   2,[Ion Weather Bureau]
Check   [Voltage,,]
Check   [moderate]
X       [: (],[(]
Y       [: (],[,,]
Keep    Rhombe 11
End

; *** Ion storm forecast 'harmless/vanishing'
; *** must be last forecast template
Message Marker
Check   1,[ ION ]
Check   2,[Ion Weather Bureau]
Check   [Voltage,,]
X       [: (],[(]
Y       [: (],[,,]
Keep    Rhombe 10
End

; *** ship damaged in ion storm
Message Marker
Check   1,[ION Storm]
Check   4,[ship is caught in]
Check   13,[damaged and pulled to]
X       14,[ (]
Y       14,[,,]
Keep    Cross 13
End

; *** ship damaged by energy vortex
Message Marker
Check   1,[Energy Vortex]
Check   4,[Inside Ion storm]
Check   12,[damaged and thrown to]
X       13,[ (]
Y       13,[,,]
Keep    Cross 13
End

; *** ship destroyed in ion storm
Message Marker
Check   1,[ION Storm]
Check   4,[ship is caught in]
Check   13,[destroyed at]
X       14,[ (]
Y       14,[,,]
Keep    Cross 13
End

; *** ship destroyed by energy vortex
Message Marker
Check   1,[Energy Vortex]
Check   4,[Inside Ion storm]
Check   12,[destroyed at]
X       13,[ (]
Y       13,[,,]
Keep    Cross 13
End

; *** Scanning known enemy ships
Message Common
Check   1,[ENEMY SHIP DATA]
Check   3,[information from our]
Keep    Rhombe 12
End

; *** Scanning known allied ships
Message Common
Check   1,[ALLIED SHIP DATA]
Check   3,[information from our]
Keep    Rhombe 3
End

; *** Scanning own Jump Gates ...
Message Marker
Check   1,[JUMP GATE]
Check   4,[is located at]
X       [located at],[X:]
Y       [located at],[Y:]
Keep    Rhombe 14
End

; *** ... and all Jump Gates 
Message Marker
Check   1,[UFO DATA]
Check   4,[Jump Gate]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Square 14
End

; *** Jump Gate attacked
Message Common
Check   1,[JUMP GATE]
Check   5,[Jump Gate has sustained]
Keep    Flag 14
End

; *** Jump Gate destroyed
Message Common
Check   1,[JUMP GATE]
Check   3,[You have attacked Jump Gate]
Check   5,[has been destroyed]
Keep    Flag 15
End

; *** Chameleon Device
Message Common
Check   1,[RACEPLUS]
Check   3,[Chameleon Device]
Check   4,[is activate]
Keep    Circle 6
End

; *** Captured by Gorbie
Message Common
Check   1,[Capture Report]
Check   5,[are being pulled]
Check   7,[too powerful]
Keep    Flag 12
End

; *** Tachyon Report
Message Marker
Check   1,[Tachyon Report]
Check   5,[cloaked ship]
X       [(],[(]
Y       [(],[,,]
Keep    Flag 14
End

; *** Ship has been robbed
Message Common
Check   1,[Sub Space Message]
Check   4,[have been robbed]
Keep    Flag 14
End

; *** ship flying through enemy minefield
Message Common
Check   1,[SUBSPACE MESSAGE]
Check   4,[have passed through]
Check   7,[mines last turn]
Keep    Flag 14
End

; *** ship flying through enemy minefield
Message Common
Check   1,[Ship Message]
Check   5,[have passed through]
Check   7,[last turn]
Keep    Flag 14
End

; *** Warp Signature Report
Message Marker
Check   1,[WARP SIGNATURE REPORT]
Check   4,[engaging its Warp]
X       5,[(]
Y       5,[,,]
Keep    Flag 14
End

; *** Remote ID
Message Common
Check   1,[Enemy Ship Report]
Check   3,[ExploreShip report]
Check   6,[Drivetech]
Keep    Circle 12
End

; *** Anomaly Ship Reports
Message Common
Check   1,[Ship Report]
Check   3,[From ship:]
Keep    Flag 6
End

; *** Sneak Attack
Message Common
Check   1,[SURPRISE ATTACK]
Check   5,[ship has been]
Check   6,[surprise-attacked]
Keep    Flag 14
End

; *** Sweet Talk
Message Common
Check   1,[Diplomacy Report]
Check   4,[We have]
Check   5,[talked the captain]
Keep    Flag 15
End

; *** Rebel Support Mission
Message Common
Check   1,[Rebel Alert]
Check   4,[Rebels are gaining popularity]
Keep    Flag 12
End

; *** Scanning Obelisks
Message Marker
Check   1,[UFO DATA]
Check   4,[Obelisk]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Rhombe 2
End

; *** Obelisk Encounter
Message Marker
Check   1,[Obelisk Encounter]
Check   3,[has encountered]
X       [(],[(]
Y       [(],[,,]
Keep    Flag 2
End

; *** Moving Mines
Message Marker
Check   1,[Moving Mines]
Check   7,[has been moved]
X       [now at],[at ]
Y       [now at],[:]
Keep    Flag 3
End

; *** UFO4VPA Fleet Analysis
Message Common
Check   1,[Fleet (]
Keep
End

; *** UFO4VPA Basic Score
Message Common
Check   1,[Basic Score >>]
Keep
End

; *** UFO4VPA PTSCORE
Message Common
Check   1,[PTSCORE (]
Keep
End

; *** Wormhole add-on (I)
;Message Wormhole
Message Marker
Check   1,[Sub Space Message]
Check   3,1,From
Check   5,[Wormhole sighted at]
;Id      [(ID #],[ID #],[)]
X       6,[ ]
Y       6,[,,]
;Mass    11,[at:]
;Stable  11,[Appears]
Keep    Circle 13
End

; *** Wormhole add-on (II)
;Message Wormhole
Message Marker
Check   1,[Sub Space Message]
Check   3,1,From
Check   5,[Our scanners detected a wormhole]
;Id      [(ID #],[ID #],[)]
X       [at location],[location]
Y       [at location],[,,]
;Mass    11,[at:]
;Stable  11,[Appears]
Keep    Circle 13
End

; *** ... and all Wormholes 
Message Marker
Check   1,[UFO DATA]
Check   4,[Wormhole]
X       [at (],[at (]
Y       [at (],[,,]
Keep    Square 13
End

; *** Scanning Wormhole waypoint
;Message Marker
;Check   1,[UFO WAYPOINT DATA]
;Check   4,[Wormhole]
;X       [at (],[at (]
;Y       [at (],[,,]
;Keep    Square 8
;End

; *** Onyx Ravius Beam
Message Common
Check   1,[RAVIUS BEAM]
Check   5,[Onyx ship has engaged]
Check   8,[has been raised]
Keep    Flag 15
End

; *** successful Thorn boarding party
Message Common
Check   1,[RACEPLUS]
Check   3,[successfully]
Check   4,[boarding party]
Keep    Flag 15
End

; *** unsuccessful Thorn boarding party
Message Common
Check   1,[RACEPLUS]
Check   4,[boarding party]
Check   5,[There were no]
Keep    Flag 12
End

; *** Gryphon Board Base
Message Common
Check   1,[WARRIORS REPORT]
Check   5,[Our glorious warriors]
Check   6,[starbase]
Keep    Flag 15
End

; *** Crystal Oscillator I
Message Common
Check   1,[CRYSTAL OSCILLATOR]
Check   5,[engaged our Oscillator]
Check   6,[Device]
Keep    Flag 15
End

; *** Crystal Oscillator II
Message Common
Check   5,[Crystal ship]
Check   6,[oscillator]
Check   7,[are shattering]
Keep    Flag 12
End

; *** our ship cloak-towed
Message Common
Check   1,[Cloaked-tow]
Check   5,[have been towed]
Check   7,[cannot engage]
Keep    Flag 14
End

; *** Ground Bombardment
Message Common
Check   1,[ORBITAL BOMBARDMENT]
Check   4,[bombarding the surface]
Check   5,[of the planet]
Keep    Flag 14
End

; *** Fighter Transfer
Message Common
Check   1,[Sending Fighters]
Check   2,[has sent]
Check   3,[target ship]
Keep    Flag 14
End

; *** Humanoid Revolt (I)
Message Common
Check   1,[<<< Humanoid revolt]
Check   4,[is protesting]
Check   5,[our way of life]
Keep    Flag 12
End

; *** Humanoid Revolt (II)
Message Common
Check   1,[<<< Humanoid revolt origin]
Check   3,[humanoid revolt]
Check   4,[incited by]
Keep    Flag 14
End

; *** new Warp Interdictor created
Message Common
Check   1,[WARP INTERDICTOR]
Check   4,[have disassembled]
Check   6,[create a functional Warp]
Keep    Flag 15
End

; *** Gorbie Assault
Message Common
Check   1,[Gorbie assault]
Check   3,[gorbie has arrived]
Check   6,[orders to surrender]
Keep    Flag 12
End

; *** Native Gifts (Unity add-on)
Message Common
Check   1,[Celebrating natives]
Check   3,[We have kept]
Keep    Flag 10
End

; *** Exploding Mines
Message Common
Check   1,[Exploding minefield]
Check   4,[ordered]
Check   5,[to explode]
Keep    Flag 14
End

; ************* NEW DEFINITIONS FOR UFO4VPA ***************
; ********************** stop here ************************
; *******************************************************

; ************************
; ** Added by Steffen Frey
; ************************

; *** Mineexplosions
Message Explosion
Check   1,[Long Range Sensors]
Check   2,[Mine fields exploding]
Check [Minefield at]
;X       [Between (],[(]
;Y       [Between (],[,,]
;Keep    Flag 6
X       [(],[(]
Y       [(],[,,]
Keep    Rhombe 7
Name    5,2
End

; *** Build Queue
Message E-Mail
Check 1,[Build Queue]
Keep
End

; *** ASCORE
Message E-Mail
Check 1,[ASCORE]
Keep
End

; *** PQBOOST
Message E-Mail
Check 1,[PQBOOST]
Keep
End

; *** PTScore
Message E-Mail
Check 1,[Turn]
Keep
End

; *** UFO4VPA
Message E-Mail
Check 1,[MINEFIELD DATA]
Keep
End

; *** UFO4VPA
Message E-Mail
Check 1,[ENEMY SHIP DATA]
Keep
End

; *** AutoTroll
Message E-Mail
Check 1,[AutoTroll]
Keep
End

; UFOScan Scanned UFO Object
Message Marker
Check   1,[UFO Scanner]
Check   [Location:]
X       [Location:],[Location:]
Y       [Location:],[/]
Keep    Flag 13
End

; PHOST Experience
Message E-Mail
Check 1,[EXPERIENCE]
Keep
End
