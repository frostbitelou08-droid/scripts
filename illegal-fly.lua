--[[
    Illegal Soccer - Fly v26  (Roblox / Delta executor, MuMu Player)

    v26 (after the v25 test - "moves clean on my screen, goes up, but my main still can't see it"):
      * WHY THE MAIN SAW NOTHING: v22-v25 ANCHORED the character parts to stop physics
        pulling the root down. Roblox never replicate an Anchored part's CFrame from the
        client, so while anchored the only way the server/other players could know our
        spot was the patched MovementUpdate packet - and that alone did not move us.
        v15-v20 stayed UNANCHORED and the main DID see the alt move: that is client-owned
        physics replication. So v26 stop anchoring and let physics replication carry it.
      * New PHYS button (default ON = unanchored / replicated). OFF brings the anchor back
        (the v25 look: clean local motion, invisible to others). Toggle without reloading.
      * CFrame (whole rig) + velocity are re-asserted in every frame phase so gravity
        (150) cannot drop the free-flying rig between frames; controller stays suspended.

    v25 (after the v24 scan - "main can't see it in the air; no pull-back while floating,
        but flying around teleports me back"):
      * WHY FLYING AROUND TELEPORTED YOU BACK: the root kept getting reset onto the floor
        by physics (scan: root y 1.96 vs stream y 11.69, rootFights 6796, anchored=false
        even though v22 set it), so the gap guard (gap > 14 studs for 0.5 s -> snap the
        stream back to the root) fired the moment you moved sideways and dragged the
        flight back down. Hovering in place stayed under the 14-stud gap, so it looked
        fine until you flew.
      * Anchor EVERY BasePart of the character while flying (not just the root) and
        re-assert it in every frame phase; SCAN now report anchHeld / anchLost / anchSet.
      * The gap guard now only snap when the root STAYED put (>14 studs away for 0.45 s)
        - a real faceoff/goal teleport - not while the rig is being written.
      * Default packet is POS again (the one your main saw move). AUTO now mean "POS on
        the ground, FULL motion block only while airborne" - tap PKT to test the air.

    v24 (after the v23 video - alt unfreezes + moves on main, but root y stayed 4 and never climbed):
      * WHY IT NEVER CLIMBED: the panel read "FLY: ON [CFRAME] y=4 v=17" with AUTO BALL OFF
        and LOOK ON. LOOK mode aimed straight along the camera (level / down at the pitch),
        so the flight target never went above standing height, and with AUTO BALL off +
        no key held there was no idle lift either. LOOK now add an upward bias (+0.45)
        so it climb as it fly, the ball hover is 6.5, the idle hover is ground + 8 in
        EVERY mode (auto on or off), and vertical speed is full speed (was 0.8x).
      * CLIMB-FIRST STREAM: when most of the distance left to the target is vertical, the
        stream spend its whole speed budget on y so the climb is not slowed by horizontal travel.
      * PKT gains a VERT mode (cycle POS -> VERT -> AUTO -> FULL -> OFF): position + the one
        vertical-speed byte (b10 = vy x2) only, leaving the rest of the game's state bytes
        alone - try it when flying up if POS still keep you on the ground.
      * Stream default 30/s (auto-slow floor 14, recover to 30). Config is version-stamped:
        the first v24 load resets the saved LOOK/AUTO toggles (the old file had LOOK:ON /
        AUTO BALL:OFF saved) and the crushed stream speed.
      * Status line + diag now show root y (ry), stream y (ny) and target y (ty) so a
        screenshot / scan tells whether the server or the script kept you down.
      * Panel title finally say v24 (it still said v18).

    v23 (after the v22 test - "making more progress, still pulled back after ~1 s, main can't see it"):
      * The v21/v22 packets wrote the motion bytes (b9-b14) on EVERY packet; main lost
        the alt on the main screen exactly when that started (v20 still saw it, v21/v22
        did not). Default packet is POS again: x/y/z only, the state bytes exactly as
        the game wrote them (the packet the server accepted in v15/v18/v20).
      * Stream default 20 studs/s (auto-slow floor 12, recovers to 24) - v18/v19 moved
        on other screens at that speed.
      * The anchored root stays (v22) - the alt now moves on its own screen.
      * Diag + SCAN now show ry/ny (root y vs stream y) and lastPull so the next scan
        tells which side pull the alt back.
      * PKT button cycles POS -> AUTO -> FULL -> OFF. A saved AUTO/FULL config from
        v21/v22 is ignored on load (POS is forced) - use the button to try the others.

    v22 (after the v21 SCAN - "pulls me back when I move forward or up"):
      * THE STREAM WAS BEING PULLED BACK TO THE FLOOR BY OUR OWN GUARD. v21 scan:
        rootPos y 1.96 (standing on the floor) vs netPos y 5.37 (stream/target),
        rootFights 217 on sent 218, tp=7, corr=0. The local root never followed the
        stream, so the v20 runaway guard (gap > 4 for 0.4 s -> stream = root)
        fired every 0.4 s and dragged the whole flight back down to the ground.
        Now the root is ANCHORED while flying (CFRAME/SMALL): physics and the
        suspended controller cannot move it, writeRoot() still place it at the
        stream every frame, and the server still get the position from the patched
        MovementUpdate packet (not from the anchored part) - so nothing breaks on
        other screens. The guard now only act on a real drift > 14 studs.
      * While FLY is on the root is released (anchor off) on stop / unload.
      * Diag + SCAN show anch=yes/no.

    v21 (after the v20 SCAN - the alt rose, then the game pulled it back down):
      * THE STREAM WAS CRAWLING AT 4 studs/s. v20's auto-slow cut netMax to 6 and
        SAVED it; loadCfg() then loaded 4. With the stream that slow the root never
        followed it (rootPos y 1.96 vs netPos y 3.94, tp=70 resets). v21: the auto-slow
        has a floor of 16, recovers +15% up to 30 after 2 s without new corrections,
        and a saved value below 20 is ignored.
      * THE PACKET SAID "STANDING STILL" WHILE FLYING. PATCHST v20 showed
        bytes 9-14 = [0 0 0 142 128 0]: mode AUTO only wrote the move direction,
        vertical speed and air-state bytes once the stream was above the ground, so
        every ground-level packet still said "grounded, standing still" while the
        position said otherwise. AUTO now write the FULL motion block on every
        packet while FLY is on: dir x20 (scaled by the stream's horizontal speed),
        vy x2, air 1 rising / 2 airborne / 0 grounded - position and motion agree.
      * HOVER WITH NO BALL: with no ball in range the target stayed at standing
        height (stream y 3.94 = ground), so the alt never left the ground. It now
        hover at ground + 5 studs, so pressing F lift off even with no ball around.
      * A server correction is no longer treated as a game teleport: a root jump
        only reset the stream when no MovementCorrection arrived in the last 0.5 s
        (or the jump was > 25 studs).

    v20 (after the v19 SCAN + "in the air the character stays still but can turn"):
      * ROOT CAUSE of "stays still in the air": the new Roblox character rig is
        held together by BallSocketConstraints (14 of them) + AnimationConstraints.
        Writing only root.CFrame moved the ROOT PART while the body parts stayed
        where they were, so physics snapped the root straight back to the body
        (v19 scan: rootPos 29.9,1.97,40.0 vs netPos 202,9,301 = 313 studs apart,
        rootFights=4405, and the root sat 2 studs sunk in the floor). The body
        still turned because the rotation went through the joints.
        NOW: writeRoot() move the WHOLE character with model:PivotTo(delta) (falls
        back to root.CFrame), so the rig and the root travel together.
      * The game's controller was still being FED our flight direction every frame
        (SetMoveCommand), which is what kept turning/steering the body. In local
        drive mode the controller now only ever get ZERO.
      * Runaway guard: if the root stay > 4 studs from the stream for 0.4 s, the
        stream re-anchor onto the root instead of marching on alone (no more
        313-stud drift, no more teleport-back loops).
      * SPEED: the user saw the pull-back only above a certain stream speed. The
        stream now start at 20/s (was 45) and AUTO-SLOW itself (x0.8, floor 6)
        whenever server corrections arrive - so it settle at the fastest speed
        the server actually accept instead of fighting it.


    v19 (after the v18 SCAN: main SAW the alt move but late + glitchy):
      * v18 scan: mode=POS (the position-only packet the server accepted), srvApplied=8
        on corr=16 - every server correction snapped the stream back to the server's
        LAGGING copy, so other screens saw the alt stutter back and forth. v19 only
        resync to a correction that is > 20 studs away (a real faceoff/teleport).
      * PKT mode AUTO is the default again: position always, and the airborne state
        bytes (b9/b10/b11/b14) once the stream is above the ground, so the server can
        take the climb while the ground stamp (POS) stays the proven one.
      * Old v18 "POS" configs map to AUTO. srvLag is printed in SCAN.

    v18 (after the v17 SCAN + the v8 REC rows decoded by hand):
      * THE PACKET'S STATE BYTES ARE THE MOVE INTENT. The v8 REC rows (211 real
        packets) decode cleanly: b9,b11 = horizontal move direction x 20 (i8 each),
        b10 = vertical speed x 2 studs/s (i8), b12,b13 = aim (yaw-ish), b14 = 0
        grounded / 1 rising (vy > 8) / 2 airborne. While FLY is on the game's
        controller is suspended, so those bytes said "standing still, on the ground"
        while x/y/z said something else - the server ignored the whole thing
        (v15/v17 scans: corr=0, root snapped back every frame, main never saw it).
      * PKT button (default FULL) cycles FULL -> POS (x/y/z only = the v15 packet)
        -> OFF (the game's own packet). FULL write all six bytes from the stream.
      * Teleport resync: a one-frame root jump > 8 studs (faceoff / goal reset) now
        snap the stream onto the new spot (v17 scan: stream 146 studs from root, which
        was the "tp to the edge of the map off faceoff").
      * Stream default 45 studs/s (was 30), NET -/+ = 8 per tap.

    v17 (after the v16 SCAN): v16 broke what v15 had. The diff v15 -> v16 was
    tiny: hover 2.5 -> 4.5 (target 2 studs above the floor), and a blind "air
    flag" write (byte 14 = 1 once the stream was above ground + 0.15). With that
    byte the server dropped the WHOLE MovementUpdate - the main could not see the
    alt at all (v16 scan: patchedPkts=3033 but root yanked back, maxGap 185).
      * Default packet = v15: leave the game's own state bytes alone, only x/y/z.
      * AIRFLG button (default OFF): write the real airborne encoding measured
        from the v8 REC rows - byte 10 (1-based) = vertical speed in studs/s
        (signed), byte 14 (1-based) = 1 rising / 2 falling. Tap it to test the
        airborne packets without reloading.
      * Stream default 20 -> 30 studs/s (NET -/+ still work, 6 per tap).
      * Reverts the v16 blind writes; keeps the v16 MovementCorrection parser,
        hover 4.5 and the 2-stud lift.

    v15 (after the v14 SCAN):
      * CAMERA LEFT BEHIND: the game update its camera early in the frame
        (RenderPriority.Camera) from the root position the game/server put back
        every frame, so the view stayed behind while the character was at the ball.
        step() run at priority 2000 (after the camera update) and now keep the
        camera at the same offset from the root every frame while flying.
      * STUCK IN THE GROUND: the remembered ground height (3.94, from the spawn)
        was clamped everywhere. The floor is now raycast under the character
        (FLY on, while flying, FLY off) and the root is put back on top of it.
      * HUMAN: back to the v13 state while flying (PlatformStand + Physics - the
        only one where the character actually move on screen). Within ~4.5 studs
        of the ball the humanoid is let go for a moment so it can grab the ball.
      * SERVER: v14 streamed 60 studs/s (2 studs a packet). The server probably
        only take walking-speed steps: the stream default is 20/s now (NET -/+).
      * PACKET: with no learned air state, use the encoding from the v8 REC dump:
        byte 13 = 1 while airborne, byte 9 = vertical speed (~0.8 studs/s per
        unit). SCAN also show PATCHST (the bytes we sent).
      * No more "teach jump" gate on the first F (the game block the native jump,
        so it never produced air packets).

    v12 (after the v11 SCAN): the alt was going half into the ground instead of
    up. The scan showed why:
      * AUTO BALL was chasing a ball parked ~2900 studs away (y = -32) - the
        stream marched below the floor and the root was written into the ground
        (netPos y 1.5 vs standing 3.92). Now a ball further than S.ballRange
        (220 studs) is ignored, and nothing ever go below the standing ground
        height S.groundY (target, stream and root write are all clamped).
      * the state-byte learning never ran (gHits=0, airHits=0) because S.hum was
        only set while flying, so the packets kept saying "on the ground". The
        learning now find the humanoid from the root while FLY is off - jump
        once with FLY off; status says "air:y" once learned.
      * the server WAS sending MovementCorrection about us (17 of them, y=3.92)
        but the code compared the Instance to the Player object, so mine=false
        and the server position was never used. It now recognise our character /
        player, read x,y,z straight from the correction, and resync only the
        horizontal position (a server that pin the y must not undo the climb).
      * revert detection tolerate the normal physics step (no more spurious
        reverts at 60 studs/s).

    v11 (after the v10 SCAN): the patched packets DO reach the server - the main
    could see the alt slide around, but not go up: the server only trust the y
    when the state bytes (8-13) say "airborne", and the root kept being yanked
    back by the game's own controller that v8 left running. v11:
      * SUSPEND the game's controller while flying again (CharacterControllers.
        Suspend + ControllerManager off + PlatformStand) - safe now that the
        packets carry the position; the controller is resumed on FLY off.
      * The local-revert slowdown that crushed netMax to 4 is gone (only a real
        server MovementCorrection slow the stream now); default 60 studs/s.
      * Learn the AIRBORNE state bytes from the game's own packets while FLY is
        off (grounded vs FloorMaterial Air) and write them into the packet while
        flying, so the server take our y.
      * If the game stop firing MovementUpdate while suspended, fire the packet
        ourselves (same buffer shape, fresh sequence id) at 30/s.
      * SUSP button on the panel to toggle the controller suspension live.

    v10 (after the v9 flying scans): the codec was right and the game did send
    our flight position, but the server kept putting the character back. v9 moved
    the local character 70 studs/s and told the server about it in one jump; the
    server validates the movement stream and rejected it. v10 paces the position
    we REPORT: a stream (S.netPos) that only move S.netMax studs/s (default 34,
    it adapt down when the game pull us back or send a MovementCorrection), and
    the local character follow that same stream, so what you see is what the
    server was told. SCAN now also show the server's corrections/snapshots for
    us (decoded with the same codec). NET - / NET + buttons set the stream speed.


    v9 (after the v8 REC dump): the MovementUpdate buffer format is now KNOWN and
    hard-coded instead of being measured at runtime:
      bytes 0-1  u16 id (same value repeated in bytes 14-15)
      bytes 2-3  i16 x * 32   (1/32 stud)
      bytes 4-5  u16 y * 32
      bytes 6-7  i16 z * 32
      bytes 8-13 heading / state (untouched)
    Every MovementUpdate sent while FLY is on now carry the flight position in
    bytes 2-7, so the server (and everyone else's screen) gets our position.
    The codec is checked live against the real position while not flying (the
    diag line show codec ok/bad), and REC still work as a cross-check.

    v8 (after the v7 SCAN): the MovementUpdate payload is a 16-byte buffer that
    hold no f32/f64 position, so v7 could patch nothing. v8 MEASURE the format:
      * REC (5s): with FLY off, walk around / jump while the script record every
        MovementUpdate buffer together with the real character position.
      * AUTO-DECODE: every bit window of the buffer is tested for the field whose
        value track x, y and z (linear fit). If all three are found the fields are
        kept in S.dec and every MovementUpdate the game send is rewritten with the
        flight position while FLY is on.
      * GENTLE FLY: FLY no longer call Suspend / PlatformStand / disable the
        controller, so the character cannot freeze or lose its spawn again - it
        only write the local position and patch the outgoing buffer.
      * The report + the raw sample rows are copied to the clipboard.

    v7 (after the v6 SCAN): MovementUpdate's payload is an opaque Luau "buffer"
    (args: buffer, character, nil) - v6 found no Vector3 in it so nothing was ever
    sent. v7 finds the character's position inside that buffer as an f32 x,y,z
    triple and, while flying, writes the flight position into the buffer IN PLACE
    before the game fires it, so the game's own MovementUpdate carries our spot.

    v6 (after the v5 SCAN): MovementUpdate is the remote the game fires ~30x/s
    to the server. v5 counted those 710 calls but stored no payload; v6 stores
    the payload args, shows every Vec3 argument (with its distance to the root)
    in SCAN, learns which argument is the position, and when SEND MOVE is ON
    while flying, forwards each MovementUpdate with our flight position and
    velocity written into it - that is the message the server actually accepts.

    v5 (after the v4 SCAN dump): the character is driven by the new
    ControllerManager + GroundController/AirController stack and the game's
    CharacterControllers module (which has Suspend / Resume / IsSuspended).
    v5 therefore:
      * calls CharacterControllers.Suspend(character) when fly turns on (Resume
        when it turns off) and freezes the ControllerManager controllers,
      * ALSO feeds SetMoveCommand every tick with the flight vector,
      * SNIFFS the game's Movement* remotes (MovementUpdate / MovementSnapshot /
        MovementCorrection / MovementRehandshake) with a namecall hook so the
        SCAN button now shows their real payload - that is the message the server
        accepts if local writes are refused.
    v4 notes:

    v3 wrote CFrame + velocity locally on an unanchored, supposedly client-owned
    root. It still snapped back on the player's screen and nobody else saw it move:
    this game moves characters with ITS OWN controller
    (ReplicatedStorage.Modules.Characters.CharacterControllers, the same module the
    v35 bot steers with SetMoveCommand), which keeps the real position on its side.
    A local physics/CFrame write loses that fight.

    v4 therefore:
      * drives through the game's OWN movement API (SetMoveCommand with a full 3D
        flight vector + Jump while climbing) when the local write is being fought,
      * neutralizes everything that can fight a local write: every mover/constraint
        inside the character is disabled every tick, the game's move command is
        zeroed, PlatformStand + Physics state are held,
      * has a SCAN button that dumps the game's movement modules, remotes, the
        character's constraints and the root's network owner to the clipboard.

    Modes (MODE button cycles): AUTO -> CFRAME -> SMALL -> VEL -> CTRL3D
      AUTO    starts as CFRAME; if the game keeps overwriting the position it
              switches itself to CTRL3D (the game's own controller).
      CFRAME  local CFrame + velocity (v3 approach, now with movers disabled).
      SMALL   same, capped at ~30 studs/s - for teleport-style anti-cheat.
      VEL     local velocity only (physics moves the part).
      CTRL3D  the game's own SetMoveCommand with a 3D vector (+ jump to climb).

    Load in Delta:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/frostbitelou08-droid/scripts/main/illegal-fly.lua"))()

    Keys: F = fly on/off, H = unload, W A S D = steer, Space = up, LeftShift / LeftCtrl = down.
    AUTO BALL (default ON): while flying, it carries you to the ball.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

local genv = (type(getgenv) == "function" and getgenv()) or _G
if type(genv.IllegalFlyStop) == "function" then pcall(genv.IllegalFlyStop) end

local CFG_FILE = "illegal-fly-config.json"
local COL_ON = Color3.fromRGB(40, 90, 150)
local COL_OFF = Color3.fromRGB(48, 55, 72)
local COL_BG = Color3.fromRGB(18, 20, 30)
local COL_TXT = Color3.fromRGB(240, 242, 250)
local COL_DIM = Color3.fromRGB(150, 160, 180)
local COL_WARN = Color3.fromRGB(230, 150, 60)
local ZERO = Vector3.new(0, 0, 0)

local MODES = { "AUTO", "CFRAME", "SMALL", "VEL", "CTRL3D" }

-- compact one-line description of a value (for the Movement remote sniffer)
local function descVal(v, depth)
  depth = depth or 0
  -- NOTE: this runs before typ() is declared below, so it must not call typ()
  local okT, t = pcall(typeof, v)
  if not okT then t = type(v) end
  if t == "Vector3" or t == "Vector2" or t == "CFrame" or t == "Color3" or t == "UDim2" then return tostring(v) end
  if t == "table" and depth < 2 then
    local parts, n = {}, 0
    for k, val in pairs(v) do
      n = n + 1
      if n > 10 then parts[#parts + 1] = "..."; break end
      parts[#parts + 1] = tostring(k) .. "=" .. descVal(val, depth + 1)
    end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  return t .. ":" .. tostring(v)
end

local MOVER_CLASSES = {
  AlignPosition = true, AlignOrientation = true, LinearVelocity = true, AngularVelocity = true,
  VectorForce = true, VectorVelocity = true, Torque = true,
  BodyVelocity = true, BodyPosition = true, BodyGyro = true, BodyAngularVelocity = true, BodyForce = true,
}

local S = {
  on = false,
  susp = nil, suspTried = nil, cmOff = 0,
  sniff = {}, sniffBy = {}, sniffCount = 0, sniffErr = nil, sniffHooked = false,
  samples = {}, inbound = {}, inboundHooked = 0, inHook = false, slotPos = nil, slotVel = nil,
  sentMove = 0, send = true, sendBtn = nil, lastNm = nil, lastN = 0, lastPos = nil, lastVel = nil,
  bufOffs = nil, bufPatched = 0, bufPk = 0, bufHex = nil, bufLen = 0, bufSeen = 0, bufErr = nil, bufPatchOn = true, bufLast = 0,
  speed = 70,
  smooth = 12,
  look = false,
  auto = true,
  hover = 6.5,
  groundY = nil, ballRange = 220, ballDist = nil,
  mode = "AUTO",
  effective = "CFRAME",
  gui = nil, status = nil, diag = nil, flyBtn = nil, autoBtn = nil, lookBtn = nil, modeBtn = nil, spdLabel = nil, smLabel = nil,
  root = nil, hum = nil, pos = nil, vel = nil, rot = nil, oldAnchored = nil,
  lastWrite = nil, manualUntil = 0, lastUi = 0, writes = 0, fights = 0, stateAt = 0,
  owner = "?", steps = 0, drives = 0,
  fightsAtMark = 0, markAt = 0, autoSwitched = false,
  movers = {}, moverScan = 0, ctrlAt = 0, ctrl = nil, ctrlTried = 0,
  conns = {},
  keys = {},
  holdUp = false, holdDown = false,
  gentle = false, rec = { on = false, rows = {}, untilAt = 0, t0 = 0 }, dec = nil, decStr = nil, recBtn = nil, recMsg = nil,
  codecOk = 0, codecBad = 0, codecErr = 0,
  netPos = nil, netLast = 0, netMax = 50, netReverts = 0, netResync = 0, netSent = 0, netVY = 0, airFlag = false, airBtn = nil,
  phys = false, physBtn = nil, pktMode = "AIR", netDirX = 0, netDirZ = 0, lastRootPos = nil, tpCount = 0,
  patchSt = nil, standOff = nil, floorTick = 0, camOff = nil,
  lastBuf = nil, lastPktAt = 0, selfSent = 0, selfSeq = 0, selfRemote = nil, selfAt = 0, inSelf = false, selfErr = nil,
  suspAt = 0, resumeAt = 0, gState = nil, airBytes = nil, airMask = nil, gHits = 0, airHits = 0, suspBtn = nil,
  srvCorr = 0, srvSnap = 0, srvEcho = 0, srvPos = nil, srvAt = 0, srvLines = {}, netLabel = nil,
  rootFights = 0, maxGap = 0, srvSeq = 0, srvUse = 0, srvApplied = 0, srvEchoPos = nil,
  teach = false, teachAt = 0, teachUntil = 0, teachJumps = 0, airTried = false,
}

local function setp(obj, prop, value)
  return pcall(function() obj[prop] = value end)
end

local function typ(v)
  local ok, r = pcall(typeof, v)
  if ok then return r end
  return type(v)
end

local function connect(sig, fn)
  local c = sig:Connect(fn)
  S.conns[#S.conns + 1] = c
  return c
end

local function loadCfg()
  pcall(function()
    if type(isfile) == "function" and type(readfile) == "function" and isfile(CFG_FILE) then
      local t = readfile(CFG_FILE)
      if type(t) ~= "string" then return end
      -- v24: old saved toggles (LOOK:ON / AUTO BALL:OFF) and a crushed stream speed are
      -- reset once on the first v24 load; after that the file carry "v":24 and work as usual.
      local fresh = not t:find('"v"%s*:%s*27')
      if fresh then S.look = false; S.auto = true; S.netMax = 50; S.phys = false end
      local sp = t:match('"speed"%s*:%s*([%d%.]+)')
      if sp then S.speed = math.clamp(tonumber(sp) or 70, 10, 400) end
      local sm = t:match('"smooth"%s*:%s*([%d%.]+)')
      if sm then S.smooth = math.clamp(tonumber(sm) or 12, 2, 40) end
      if t:find('"look"%s*:%s*true') then S.look = true end
      if t:find('"auto"%s*:%s*false') then S.auto = false end
      local nm = t:match('"netMax"%s*:%s*([%d%.]+)')
      -- v21: ignore crushed saved speeds (v20 saved 6 and loaded 4 -> crawl)
      if nm and not fresh then S.netMax = math.clamp(tonumber(nm) or 50, 24, 140) end
      if t:find('"airFlag"%s*:%s*true') then S.airFlag = true end
      -- v23: POS is the packet the server accepted - a saved AUTO/FULL from v21/v22 is
      -- ignored so the next load is always the proven packet (the PKT button still cycle).
      S.pktMode = "AIR"
      if fresh then S.phys = false
      elseif t:find('"phys"%s*:%s*false') then S.phys = false else S.phys = true end
      local md = t:match('"mode"%s*:%s*"(%u+)"')
      if md then
        for _, m in ipairs(MODES) do if m == md then S.mode = md end end
      end
    end
  end)
end

local function saveCfg()
  pcall(function()
    if type(writefile) == "function" then
      writefile(CFG_FILE, string.format('{"v":27,"speed":%d,"smooth":%d,"look":%s,"auto":%s,"mode":"%s","netMax":%d,"airFlag":%s,"pkt":"%s","phys":%s}',
        math.floor(S.speed + 0.5), math.floor(S.smooth + 0.5),
        S.look and "true" or "false", S.auto and "true" or "false", S.mode,
        math.floor((S.netMax or 45) + 0.5), S.airFlag and "true" or "false", S.pktMode or "POS", S.phys and "true" or "false"))
    end
  end)
end

-- ===== world =====
local function getRig()
  local char = LP.Character
  if not char then return nil end
  local hum = char:FindFirstChildOfClass("Humanoid")
  local root = char:FindFirstChild("HumanoidRootPart")
  if (not root) and hum then root = hum.RootPart end
  if root and root:IsA("BasePart") and hum and hum.Health > 0 then
    return root, hum
  end
  return nil
end

local function getBall()
  local b = Workspace:FindFirstChild("Ball")
  if (not b) and Workspace.FindFirstChild then
    local ok, found = pcall(function() return Workspace:FindFirstChild("Ball", true) end)
    if ok then b = found end
  end
  if b and b:IsA("BasePart") then return b end
  return nil
end

-- the game's own movement module (same one the v35 bot uses)
local CTL_PATH = "Modules.Characters.CharacterControllers"
local function getControllers()
  local now = os.clock()
  if S.ctrl then return S.ctrl end
  if now - S.ctrlTried < 1 then return nil end
  S.ctrlTried = now
  local ok, mod = pcall(function()
    local node = RS
    for part in string.gmatch(CTL_PATH, "[^.]+") do
      node = node and node:FindFirstChild(part)
      if not node then return nil end
    end
    if node and node:IsA("ModuleScript") then return require(node) end
    return nil
  end)
  if ok and type(mod) == "table" then S.ctrl = mod end
  return S.ctrl
end

-- v13: undo a suspension / PlatformStand left behind by an earlier run so the game's
-- controller move the character again (this was the "alt frozen as soon as the script
-- loads, unfreezes when F is pressed" symptom).
local function freeRig()
  local root, hum = getRig()
  if not root then return false end
  if S.unanchorRig then pcall(S.unanchorRig, root) end
  local fixed = false
  if hum and hum.PlatformStand == true then
    pcall(function() hum.PlatformStand = false end)
    fixed = true
  end
  local ctrl = getControllers()
  if ctrl and type(ctrl.IsSuspended) == "function" then
    local okQ, q = pcall(ctrl.IsSuspended, root.Parent)
    if okQ and q and type(ctrl.Resume) == "function" then
      pcall(ctrl.Resume, root.Parent)
      fixed = true
    end
  elseif ctrl and type(ctrl.Resume) == "function" then
    -- v14: resume unconditionally too - IsSuspended can fail/return nil on some builds
    pcall(ctrl.Resume, root.Parent)
  end
  -- v14: also switch the ControllerManager (and every controller in it) back on.
  -- v13's freeRig left them disabled after a reload, which kept the alt frozen
  -- ("it froze when I executed the script again").
  pcall(function()
    local cmF = root.Parent and root.Parent:FindFirstChild("ControllerManager")
    if cmF then
      for _, d in ipairs(cmF:GetChildren()) do
        if pcall(function() d.Enabled = true end) then fixed = true end
        pcall(function() d.Active = true end)
      end
      if pcall(function() cmF.Enabled = true end) then fixed = true end
    end
  end)
  if fixed and hum then
    pcall(function()
      if hum.FloorMaterial == Enum.Material.Air then hum:ChangeState(Enum.HumanoidStateType.Freefall)
      else hum:ChangeState(Enum.HumanoidStateType.Running) end
    end)
  end
  return fixed
end

local function scanMovers()
  S.movers = {}
  local char = S.root and S.root.Parent
  if not char then return end
  local ok, desc = pcall(function() return char:GetDescendants() end)
  if not ok or type(desc) ~= "table" then return end
  for _, d in ipairs(desc) do
    if MOVER_CLASSES[d.ClassName] then
      S.movers[#S.movers + 1] = d
    end
  end
end

local function disableMovers()
  for i = #S.movers, 1, -1 do
    local d = S.movers[i]
    if d and d.Parent then
      if d.Enabled == true then pcall(function() d.Enabled = false end) end
    else
      table.remove(S.movers, i)
    end
  end
end

-- v11: put the game's own controller out of the fight while we fly (suspend) and put
-- it back when we stop. v5/v7 froze because the packet carried no position yet; now
-- it does, so suspending is safe: local writes stick and the server get our spot.
local function applySusp(root, suspend)
  if not root or not root.Parent then return "no-rig" end
  local res = "kept"
  local ctrlS = getControllers()
  if ctrlS then
    if suspend and type(ctrlS.Suspend) == "function" then
      local okS, errS = pcall(ctrlS.Suspend, root.Parent)
      res = okS and "suspended" or ("susp-err:" .. tostring(errS))
    elseif (not suspend) and type(ctrlS.Resume) == "function" then
      local okR, errR = pcall(ctrlS.Resume, root.Parent)
      res = okR and "resumed" or ("res-err:" .. tostring(errR))
    elseif suspend then
      res = "no-Suspend()"
    end
    if type(ctrlS.IsSuspended) == "function" then
      local okQ, q = pcall(ctrlS.IsSuspended, root.Parent)
      if okQ then res = res .. " is=" .. tostring(q) end
    end
  elseif suspend then
    res = "no-ctrl"
  end
  local n = 0
  pcall(function()
    local char = root.Parent
    local cm = char and char:FindFirstChild("ControllerManager")
    if cm then
      for _, d in ipairs(cm:GetChildren()) do
        if pcall(function() d.Enabled = (not suspend) end) then n += 1 end
        pcall(function() d.Active = (not suspend) end)
      end
      pcall(function() cm.Enabled = (not suspend) end)
    end
  end)
  S.cmOff = suspend and n or 0
  if not suspend and S.hum then pcall(function() S.hum.PlatformStand = false end) end
  return res
end

-- v25: anchor the WHOLE character while we fly it - anchoring only the root did not
-- hold (v24 scan: anchored=false, rootFights 6796), so physics dragged the rig back
-- to the floor every frame. Every BasePart we anchor is remembered and released.
S.anchParts = S.anchParts or {}
S.anchorRig = function(root)
  local char = root and root.Parent
  if not char then return end
  local held = 0
  local okC, kids = pcall(function() return char:GetChildren() end)
  if (not okC) or (not kids) then return end
  for _, d in ipairs(kids) do
    if d:IsA("BasePart") then
      if d.Anchored then
        held = held + 1
      else
        if S.anchParts[d] then S.anchLost = (S.anchLost or 0) + 1 end
        pcall(function() d.Anchored = true end)
        S.anchParts[d] = true
        S.anchSet = (S.anchSet or 0) + 1
      end
    end
  end
  S.anchHeld = held
end
S.unanchorRig = function(root)
  local parts = S.anchParts
  if not parts then return end
  for d in pairs(parts) do
    if d and d.Parent then pcall(function() d.Anchored = false end) end
  end
  S.anchParts = {}
  S.anchHeld = 0
end

-- ===== core: direct CFrame drive =====
local function writeRoot(withCf, withVel)
  local root = S.root
  local wp = S.netPos or S.pos
  if not root or not root.Parent or not wp then return end
  if S.groundY and wp.Y < S.groundY then wp = Vector3.new(wp.X, S.groundY, wp.Z) end
  if withCf ~= false then
    local cfNew
    if S.rot then
      local ok, res = pcall(function() return CFrame.new(wp) * S.rot end)
      if ok then cfNew = res end
    end
    if not cfNew then
      local ok, res = pcall(function() return CFrame.new(wp) end)
      if ok then cfNew = res end
    end
    if S.anchorFly then
      if not root.Anchored then pcall(function() root.Anchored = true end) end
      if S.anchorRig then S.anchorRig(root) end
    elseif root.Anchored then
      pcall(function() root.Anchored = false end)
      if S.unanchorRig then S.unanchorRig(root) end
    elseif S.anchParts and next(S.anchParts) then
      if S.unanchorRig then S.unanchorRig(root) end
    end
    if cfNew then
      -- v20: the rig is held together by BallSocketConstraints
      -- whole character model through the pivot instead.
      local charM = root.Parent
      local moved = false
      if charM and type(charM.PivotTo) == "function" and type(charM.GetPivot) == "function" then
        moved = pcall(function()
          local delta = cfNew * root.CFrame:Inverse()
          charM:PivotTo(delta * charM:GetPivot())
        end)
      end
      if not moved then pcall(function() root.CFrame = cfNew end) end
    end
  end
  if withVel ~= false then
    local v = S.vel or ZERO
    pcall(function() root.AssemblyLinearVelocity = v end)
    pcall(function() root.AssemblyAngularVelocity = ZERO end)
    pcall(function() root.Velocity = v end)
  end
  S.writes += 1
  S.lastWrite = wp
end

-- v10: the position the server is TOLD. It move toward S.pos (the flight target)
-- at most S.netMax studs/s, so every MovementUpdate carry a small, plausible
-- step instead of a 30-stud jump that the server would reject.
S.advanceNet = function(now)
  if not S.on or not S.pos then return end
  if not S.netPos then S.netPos = S.pos; S.netLast = now; return end
  local dt = now - (S.netLast or now)
  if dt < 0.004 then return end
  if dt > 0.25 then dt = 0.25 end
  S.netLast = now
  local oldNet = S.netPos
  local delta = S.pos - S.netPos
  local dist = delta.Magnitude
  if dist < 0.001 then S.netVY = 0; S.netDirX, S.netDirZ = 0, 0; S.netSpeedH = 0; return end
  local lim = (S.netMax or 45) * dt
  if lim < 0.02 then lim = 0.02 end
  if dist <= lim then
    S.netPos = S.pos
  else
    -- v24: climb first - if most of what is left is vertical, put the whole budget on y
    local hy = math.abs(delta.Y)
    local hh = math.sqrt(delta.X * delta.X + delta.Z * delta.Z)
    if hy > 0.3 and hy > hh * 0.5 then
      local stepY = math.min(hy, lim)
      local rest = lim - stepY
      local ny = S.netPos.Y + ((delta.Y > 0) and stepY or -stepY)
      local nx, nz = S.netPos.X, S.netPos.Z
      if rest > 0 and hh > 1e-4 then
        local f = math.min(1, rest / hh)
        nx = nx + delta.X * f
        nz = nz + delta.Z * f
      end
      S.netPos = Vector3.new(nx, ny, nz)
    else
      S.netPos = S.netPos + delta.Unit * lim
    end
  end
  local gyN = S.groundY
  if gyN and S.netPos.Y < gyN then S.netPos = Vector3.new(S.netPos.X, gyN, S.netPos.Z) end
  -- v17: the vertical speed of the stream (the game's own packet carry it in b10)
  S.netVY = (S.netPos.Y - oldNet.Y) / dt
  -- v18: horizontal direction of the stream -> the packet's move-intent bytes b9/b11
  local ddx, ddz = S.netPos.X - oldNet.X, S.netPos.Z - oldNet.Z
  local ddm = math.sqrt(ddx * ddx + ddz * ddz)
  if ddm > 1e-4 then S.netDirX, S.netDirZ = ddx / ddm, ddz / ddm else S.netDirX, S.netDirZ = 0, 0 end
  S.netSpeedH = ddm / dt
  S.netSent += 1
end

-- v15: the real floor under the character (raycast). The old code remembered the
-- ground height from the spawn (3.94) and clamped the root there everywhere, which
-- is why the alt got stuck half inside the ground in other places.
S.floorYAt = function(root)
  if not root then return nil end
  local ok, res = pcall(function()
    local params = RaycastParams.new()
    local okF, ft = pcall(function() return Enum.RaycastFilterType.Exclude end)
    params.FilterType = (okF and ft) or Enum.RaycastFilterType.Blacklist
    params.FilterDescendantsInstances = root.Parent and { root.Parent } or {}
    params.IgnoreWater = true
    local hit = Workspace:Raycast(root.Position + Vector3.new(0, 3, 0), Vector3.new(0, -500, 0), params)
    if hit then return hit.Position.Y end
    return nil
  end)
  if ok and type(res) == "number" then return res end
  return nil
end

S.updateFloor = function(root, now)
  if not root then return end
  if now - (S.floorTick or 0) < 0.4 then return end
  S.floorTick = now
  local hitY = S.floorYAt(root)
  if hitY == nil then return end
  local off = S.standOff or 3.94
  if (not S.on) and root.Parent then
    local m = root.Position.Y - hitY
    if m > 1.5 and m < 8 then off = m; S.standOff = off end
  end
  S.groundY = hitY + off
end

local function initRig(root, hum)
  S.root = root
  S.hum = hum
  S.pos = root.Position
  S.vel = ZERO
  S.oldAnchored = root.Anchored
  local okRot, rot = pcall(function() local cf = root.CFrame; return cf - cf.Position end)
  S.rot = okRot and rot or nil
  S.lastWrite = root.Position
  S.writes = 0
  S.drives = 0
  S.fights = 0
  S.fightsAtMark = 0
  S.markAt = os.clock()
  S.autoSwitched = false
  S.steps = 0
  if S.unanchorRig then pcall(S.unanchorRig, root) end
  S.anchParts = {}
  S.anchLost, S.anchSet, S.anchHeld = 0, 0, 0
  pcall(function() root.Anchored = false end)
  pcall(function() root:SetNetworkOwnershipAuto() end)
  pcall(function() root:SetNetworkOwner(LP) end)
  S.netPos = root.Position
  do
    local okG, gm = pcall(function() return hum and hum.FloorMaterial end)
    if okG and gm and gm ~= Enum.Material.Air then S.groundY = root.Position.Y end
  end
  S.camOff = nil
  S.floorTick = 0
  S.lastRootPos = root.Position
  S.updateFloor(root, os.clock() + 1)
  S.netLast = os.clock()
  S.netReverts = 0
  S.netResync = 0
  S.netSent = 0
  S.srvPos = nil
  S.srvAt = 0
  local okO, o = pcall(function() return root:GetNetworkOwner() end)
  if okO and o ~= nil then S.owner = (o == LP) and "me" or "other" else S.owner = "?" end
  S.moverScan = 0
  scanMovers()
  S.stateAt = os.clock()
  -- v11: suspend the game's controller while we fly (S.gentle=false) so its
  -- GroundController cannot pull the root back; put it back when we stop.
  S.cmOff = 0
  if S.gentle then
    S.susp = applySusp(root, false)
  else
    S.susp = applySusp(root, true)
  end
  S.suspAt = os.clock()
  S.anchorFly = (S.mode ~= "VEL" and S.mode ~= "CTRL3D") and (S.phys == false)
end

local function pushUi(now)
  if now - S.lastUi < 0.1 then return end
  S.lastUi = now
  if S.status then
    if S.teach then
      S.status.Text = "learning air state - jump ..."
    elseif S.on then
      if S.effective == "CTRL3D" then
        S.status.Text = string.format("FLY: ON (game ctrl)  y=%.0f  moves %d", S.pos and S.pos.Y or 0, S.drives)
      else
        S.status.Text = string.format("FLY: ON [%s] ty=%.0f ry=%.0f ny=%.0f v=%.0f", S.effective, S.pos and S.pos.Y or 0, (S.root and S.root.Position.Y) or 0, (S.netPos and S.netPos.Y) or 0, (S.vel or ZERO).Magnitude)
      end
      if not S.airMask then S.status.Text = S.status.Text .. "  (jump once, FLY off)" end
    else
      S.status.Text = "FLY: OFF  [F]"
      if not S.airMask then S.status.Text = S.status.Text .. "  - jump once first (learns air)" end
    end
  end
  if S.diag then
    if S.on and S.root then
      S.diag.Text = string.format("v27 %s w %d fight %d gap %.1f net %.0f corr %d tp %d pat %d %s %s ry %.1f ny %.1f pull %d lost %d",
        S.effective, S.writes, S.netReverts, S.maxGap or 0, S.netMax or 20, S.srvCorr, S.tpCount or 0, S.bufPatched,
        S.phys and "PHYS" or ((S.anchorFly and root.Anchored) and "ANCH" or "free"), S.pktMode or "POS", root.Position.Y, (S.netPos and S.netPos.Y or 0), S.pulls or 0, S.anchLost or 0)
    else
      S.diag.Text = "off - press F or FLY"
    end
  end
end

-- desired velocity for this frame (manual keys, or auto-ball)
local function steer(curPos, root, hum, now)
  local cam = Workspace.CurrentCamera
  local camCf = (cam and cam.CFrame) or root.CFrame
  local look = camCf.LookVector or Vector3.new(0, 0, -1)
  local flatLook = Vector3.new(look.X, 0, look.Z)
  if flatLook.Magnitude < 1e-3 then flatLook = Vector3.new(0, 0, -1) else flatLook = flatLook.Unit end
  local rightV = camCf.RightVector or Vector3.new(1, 0, 0)
  local flatRight = Vector3.new(rightV.X, 0, rightV.Z)
  if flatRight.Magnitude < 1e-3 then flatRight = Vector3.new(1, 0, 0) else flatRight = flatRight.Unit end

  local k = S.keys
  local move = ZERO
  if k.w then move = move + flatLook end
  if k.s then move = move - flatLook end
  if k.d then move = move + flatRight end
  if k.a then move = move - flatRight end
  if move.Magnitude > 1 then move = move.Unit end

  local vertical = 0
  if k.up or S.holdUp then vertical = vertical + 1 end
  if k.down or S.holdDown then vertical = vertical - 1 end

  -- on-screen joystick (game controller) steering when not auto-flying
  if (not S.auto) and move.Magnitude < 0.05 then
    local md = hum.MoveDirection
    if md and md.Magnitude > 0.15 then
      move = Vector3.new(md.X, 0, md.Z)
      if move.Magnitude > 1 then move = move.Unit end
    end
  end

  if move.Magnitude > 0.05 or vertical ~= 0 then S.manualUntil = now + 0.7 end
  local manualActive = now < S.manualUntil

  local targetVel = ZERO
  local speed = S.speed
  if manualActive then
    if S.look then
      -- v24: LOOK used to aim flat along a level camera and never climb. Add an upward
      -- bias so LOOK always gain height (camera pitched up = climb even faster).
      local bias = (look.Y < 0.25) and 0.45 or 0.15
      local dir = look + move * 0.6 + Vector3.new(0, bias + vertical * 0.8, 0)
      if dir.Magnitude > 1 then dir = dir.Unit end
      targetVel = dir * speed
    else
      if move.Magnitude > 0.05 then targetVel = targetVel + move * speed end
      if vertical ~= 0 then targetVel = targetVel + Vector3.new(0, vertical * speed, 0) end
    end
  elseif S.auto then
    -- v12: only chase a ball that is actually near us (the lobby has a parked
    -- ball thousands of studs away), and never aim below standing ground level
    local ball = getBall()
    if ball then
      local okB, bp = pcall(function() return ball.Position end)
      if okB and bp then
        local bd = (bp - curPos).Magnitude
        S.ballDist = bd
        if bd <= (S.ballRange or 220) then
          local ty = bp.Y + S.hover
          local gyA = S.groundY
          if gyA and ty < gyA + 2.0 then ty = gyA + 2.0 end
          local target = Vector3.new(bp.X, ty, bp.Z)
          local delta = target - curPos
          local dist = delta.Magnitude
          if dist > 0.35 then
            local sp = math.min(speed * 1.15, dist * 7 + 6)
            targetVel = delta.Unit * sp
          end
        end
      end
    end
    -- v21: no ball in range -> hold a visible hover (ground + 5) instead of sagging
    -- back onto standing height, so pressing F lift off even with no ball around.
    if targetVel == ZERO then
      local gyH = S.groundY
      if gyH then
        local hoverY = gyH + math.max(S.hover or 6.5, 6)
        local dyH = hoverY - curPos.Y
        if math.abs(dyH) > 0.3 then
          targetVel = Vector3.new(0, math.clamp(dyH * 4, -speed, speed), 0)
        end
      end
    end
  end
  -- v24: idle hover in EVERY mode (also with AUTO BALL off): pressing F lift to ground + 8
  if targetVel == ZERO and not manualActive then
    local gyH2 = S.groundY
    if gyH2 then
      local hoverY2 = gyH2 + 8
      local dyH2 = hoverY2 - curPos.Y
      if math.abs(dyH2) > 0.3 then
        targetVel = Vector3.new(0, math.clamp(dyH2 * 4, -speed, speed), 0)
      end
    end
  end
  return targetVel
end

local setFly

local function step(dt)
  dt = math.clamp(dt or 0.016, 0.001, 0.1)
  if S.rec.on and S.recBtn then
    S.recBtn.Text = string.format("REC ... %.1fs", math.max(0, S.rec.untilAt - os.clock()))
  end
  -- v13: teach-jump - the air-state bytes only exist in the game's own (FLY off)
  -- packets, and v12's manual jump step was never done. On the first F we jump
  -- once for the user, collect ~1.1 s of packets, then fly automatically.
  if S.teach and not S.on then
    local nowT = os.clock()
    local rootT, humT = getRig()
    if humT then
      local grounded = true
      pcall(function() grounded = humT.FloorMaterial ~= Enum.Material.Air end)
      if S.teachJumps == 0 and nowT - S.teachAt > 0.08 then
        S.teachJumps = 1
        pcall(function() humT.Jump = true end)
        pcall(function() humT:ChangeState(Enum.HumanoidStateType.Jumping) end)
      elseif S.teachJumps == 1 and grounded and nowT - S.teachAt > 0.7 then
        S.teachJumps = 2
        pcall(function() humT.Jump = true end)
        pcall(function() humT:ChangeState(Enum.HumanoidStateType.Jumping) end)
      end
    end
    if S.airMask or nowT >= (S.teachUntil or 0) then
      S.teach = false
      if not S.airMask then S.airTried = true end
      setFly(true)
    end
    return
  end
  if not S.on then
    -- v15: learn the standing offset from the real floor while FLY is off
    local r0 = getRig()
    if r0 then S.updateFloor(r0, os.clock()) end
    return
  end
  local root, hum = getRig()
  if not root then
    S.root, S.hum, S.pos, S.vel, S.rot, S.lastWrite, S.netPos = nil, nil, nil, nil, nil, nil, nil
    return
  end
  local now = os.clock()
  if S.root ~= root then
    initRig(root, hum)
  else
    S.hum = hum
  end

  -- v18: the game teleporting us (faceoff / goal reset / respawn) must not leave the
  -- stream 150 studs behind (v17 scan: root 92.9,-9.5 vs stream -32.7,65.4 = the "tp to
  -- the edge of the map off faceoff"). A one-frame jump of the root > 8 studs = the
  -- game moved us: snap the whole stream onto the new spot.
  if S.lastRootPos then
    local rj = (root.Position - S.lastRootPos).Magnitude
    -- v21: a server correction also jump the root; only a real game teleport
    -- (faceoff/goal, no correction in the last 0.5 s, or a huge jump) reset the stream
    if rj > 8 and ((now - (S.srvAt or -9) > 0.5) or rj > 25) then
      S.tpCount = (S.tpCount or 0) + 1
      S.pos = root.Position
      S.netPos = root.Position
      S.vel = ZERO
      S.netVY = 0
      S.netDirX, S.netDirZ = 0, 0
      S.netLast = now
      S.floorTick = 0
      S.updateFloor(root, now + 1)
    end
  end
  S.lastRootPos = root.Position

  local mode = S.mode
  if mode == "AUTO" then mode = (S.autoSwitched and not S.send) and "CTRL3D" or "CFRAME" end
  S.effective = mode
  -- v22: anchor the root while we drive it locally (CFRAME/SMALL) so neither physics
  -- nor the game's controller can put it back on the floor.
  S.anchorFly = (mode == "CFRAME" or mode == "SMALL") and (S.phys == false)

  -- ---------- the game's own controller ----------
  if mode == "CTRL3D" then
    if now - (S.resumeAt or 0) > 1 then
      S.resumeAt = now
      S.susp = applySusp(root, false)
    end
    if root.Anchored then pcall(function() root.Anchored = false end) end
    if hum.PlatformStand then pcall(function() hum.PlatformStand = false end) end
    local wantVel = steer(root.Position, root, hum, now)
    local dir = wantVel.Magnitude > 0.3 and wantVel.Unit or ZERO
    local ctrl = getControllers()
    if ctrl and type(ctrl.SetMoveCommand) == "function" then
      pcall(ctrl.SetMoveCommand, root.Parent, dir)
    end
    if dir.Y > 0.25 and hum.FloorMaterial ~= Enum.Material.Air then
      pcall(function() hum.Jump = true end)
    end
    S.pos = root.Position
    S.netPos = root.Position
    S.vel = wantVel
    S.drives += 1
    S.lastWrite = root.Position
    pushUi(now)
    return
  end

  -- ---------- local drive (CFRAME / SMALL / VEL) ----------
  -- v10 stream: the root must stay where the stream (S.netPos) say. When the
  -- game yank it away the server disagree with our stream: resync there and
  -- slow the stream down so the next step is accepted.
  -- v13: the root read-back is NOT the server's verdict. The server's copy of our
  -- character arrive one round trip behind our stream, so on our own screen the
  -- root alternate between our write (S.netPos) and that lagging copy. v10-v12
  -- counted that as "the server rejected us" and dragged the stream back to the
  -- root every other frame - so the stream never got anywhere (v12 scan:
  -- reverts=172 on sent=342, netPos crawled 9 studs in 6 s) and the alt
  -- teleported back and forth. Now the root read-back only feed a fight counter
  -- (maxGap, shown in SCAN); only a real MovementCorrection addressed to our
  -- character move the stream.
  if S.netPos then
    local gap = (root.Position - S.netPos).Magnitude
    if gap > 1.5 then
      S.fights += 1
      S.netReverts += 1
      S.lastPull = root.Position
      S.pulls = (S.pulls or 0) + 1
      if gap > (S.maxGap or 0) then S.maxGap = gap end
    end
    -- v22: the v20 guard (> 4 studs for 0.4 s -> re-anchor the stream onto the root)
    -- was what PULLED THE FLIGHT BACK DOWN: the local root was stuck on the floor
    -- 3.4 studs below the stream (v21 scan: root y 1.96 vs stream 5.37, rootFights
    -- 217/218, tp=7), so the guard fired every 0.4 s and teleported the stream back
    -- to the ground. The root now stay with the stream (anchored), so the guard
    -- only act on a really big drift (> 14 studs = a faceoff teleport).
    if gap > 14 then
      if (not S.guardRef) or (root.Position - S.guardRef).Magnitude > 1.5 then
        S.guardRef = root.Position
        S.lockT = 0
      end
      S.lockT = (S.lockT or 0) + dt
    else
      S.lockT = 0
      S.guardRef = nil
    end
    if (S.lockT or 0) > 0.45 then
      S.lockT = 0
      S.guardRef = nil
      S.tpCount = (S.tpCount or 0) + 1
      S.pos = root.Position
      S.netPos = root.Position
      S.vel = ZERO
      S.netLast = now
      S.floorTick = 0
    end
  end
  -- v20: the server pull us back only above a certain speed (user test). Every 1.5 s
  -- look at whether new corrections arrived; if they did, slow the stream x0.85.
  -- v21: floor 16 (was 6 -> the stream crawled at 4/s) and recover +15% up to 30
  -- after 2 s without new corrections.
  if now - (S.adaptAt or 0) > 1.5 then
    S.adaptAt = now
    local c = S.srvCorr or 0
    if (S.adaptCorr or 0) ~= c then
      S.adaptCorr = c
      S.adaptCalm = 0
      if (S.netMax or 30) > 14 then
        S.netMax = math.max(14, (S.netMax or 30) * 0.85)
        S.adaptCut = (S.adaptCut or 0) + 1
      end
    else
      S.adaptCalm = (S.adaptCalm or 0) + 1
      if S.adaptCalm >= 2 and (S.netMax or 30) < 30 then
        S.netMax = math.min(30, (S.netMax or 30) * 1.15)
        S.adaptCalm = 0
      end
    end
  end
  if S.srvPos and S.netPos and S.srvSeq ~= S.srvUse and (now - (S.srvAt or 0)) < 0.4 then
    -- horizontal only - a server that still pin the y to the ground must not undo our climb
    S.srvUse = S.srvSeq
    local oldNet = S.netPos
    local gapS = (S.srvPos - oldNet).Magnitude
    S.srvLag = (S.srvLag or 0) * 0.7 + gapS * 0.3
    -- v19: the server's copy trail our stream by one round trip. Snapping the stream
    -- back to it on every packet was the "delayed then jump" ping-pong on other screens
    -- (v18 scan: srvApplied=8, corr=16, delta 105). Only a real displacement
    -- (faceoff / teleport, > 20 studs) move the stream now.
    if gapS > 20 then
      S.srvApplied += 1
      S.netPos = Vector3.new(S.srvPos.X, oldNet.Y, S.srvPos.Z)
      S.pos = S.pos + (S.netPos - oldNet)
      S.netLast = now
    end
  end

  -- AUTO: if the game keeps overwriting the local write, hand over to its controller
  if S.mode == "AUTO" and not S.autoSwitched and not S.send then
    if now - S.markAt > 1.2 then
      if S.fights - S.fightsAtMark >= 6 then
        S.autoSwitched = true
        print("[IllegalFly] local write is being fought (" .. tostring(S.fights - S.fightsAtMark) .. "/s) - switching to CTRL3D")
      end
      S.fightsAtMark = S.fights
      S.markAt = now
    end
  end

  local targetVel = steer(S.pos, root, hum, now)
  local a = 1 - math.exp(-dt * S.smooth)
  S.vel = S.vel + (targetVel - S.vel) * a
  if S.vel.Magnitude < 0.05 then S.vel = ZERO end
  if mode == "SMALL" and S.vel.Magnitude > 30 then S.vel = S.vel.Unit * 30 end

  S.pos = S.pos + S.vel * dt
  if S.vel == ZERO and S.netPos and (S.pos - S.netPos).Magnitude > 4 then S.pos = S.netPos end
  local gyP = S.groundY or -30
  if S.pos.Y < gyP then S.pos = Vector3.new(S.pos.X, gyP, S.pos.Z) end
  if S.pos.Y > 400 then S.pos = Vector3.new(S.pos.X, 400, S.pos.Z) end

  local flatVel = Vector3.new(S.vel.X, 0, S.vel.Z)
  if flatVel.Magnitude > 3 and S.rot then
    local okW, want = pcall(function() return CFrame.lookAt(ZERO, flatVel) end)
    if okW and want then
      local okL, lerped = pcall(function() return S.rot:Lerp(want, math.clamp(dt * 9, 0, 1)) end)
      if okL and lerped then S.rot = lerped end
    end
  end

  -- neutralize whatever the game uses to move the character (only when not gentle)
  if S.anchorFly then
    if not root.Anchored then pcall(function() root.Anchored = true end) end
  elseif root.Anchored then
    pcall(function() root.Anchored = false end)
  end
  if not S.gentle then
    if now - S.moverScan > 0.4 then S.moverScan = now; scanMovers() end
    disableMovers()
    if now - S.ctrlAt > 0.05 then
      S.ctrlAt = now
      local ctrl = getControllers()
      if ctrl and type(ctrl.SetMoveCommand) == "function" then
        pcall(ctrl.SetMoveCommand, root.Parent, ZERO)
      end
    end
    -- v15: back to the v13 state while flying - PlatformStand + Physics (the only
    -- one where the character actually move on screen; v14's live humanoid was
    -- pulled straight back by the game controller). While the ball is close the
    -- humanoid is let go for a moment so it can touch / grab the ball.
    if now - S.stateAt > 0.35 then
      S.stateAt = now
      local ballK = getBall()
      local nearBall = false
      if ballK then
        local okB, bp = pcall(function() return ballK.Position end)
        if okB and bp then nearBall = (bp - root.Position).Magnitude < 4.5 end
      end
      if nearBall then
        pcall(function() hum.PlatformStand = false end)
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
      else
        pcall(function() hum.PlatformStand = true end)
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)
      end
    end
    -- v20: do NOT feed the (suspended) game controller our direction - it was what
    -- kept steering / turning the body while the root stayed pinned to the floor.
  end
  -- v11: the game can re-attach its controller; keep it suspended while we fly
  if (not S.gentle) and now - (S.suspAt or 0) > 0.5 then
    S.suspAt = now
    local ctrlS = getControllers()
    local still = false
    if ctrlS and type(ctrlS.IsSuspended) == "function" then
      local okQ, q = pcall(ctrlS.IsSuspended, root.Parent)
      if okQ and q == true then still = true end
    end
    if not still then S.susp = applySusp(root, true) end
  end
  if S.selfSendTick then S.selfSendTick(now) end
  local okO, o = pcall(function() return root:GetNetworkOwner() end)
  if okO and o ~= nil then S.owner = (o == LP) and "me" or "other" end
  S.root = root
  if S.advanceNet then S.advanceNet(now) end
  S.updateFloor(root, now)
  if mode == "VEL" then
    writeRoot(false, true)
  else
    writeRoot(true, true)
  end
  -- v15: keep the camera on the character. The game's camera update run earlier in
  -- the frame (RenderPriority.Camera) from the root position the game/server put
  -- back every frame, so the view stayed behind while the character was elsewhere.
  -- step() run at priority 2000, after that, so this write stick for the frame.
  do
    local cam = Workspace.CurrentCamera
    if cam and root and root.Parent then
      local rp = root.Position
      if not S.camOff then
        local okCo, co = pcall(function() return cam.CFrame.Position - rp end)
        if okCo then S.camOff = co end
      end
      if S.camOff then
        local wantP = rp + S.camOff
        local cc = cam.CFrame
        if (cc.Position - wantP).Magnitude > 0.2 then
          local okC, ncf = pcall(function() return CFrame.new(wantP) * cc.Rotation end)
          if okC and ncf then pcall(function() cam.CFrame = ncf end) end
        end
      end
    end
  end
  pushUi(now)
end

local function onHeartbeat(dt)
  if not S.on then return end
  local root = S.root
  if root and root.Parent and S.pos then
    if S.effective == "CTRL3D" then return end
    if S.anchorFly then
      if not root.Anchored then pcall(function() root.Anchored = true end) end
    elseif root.Anchored then
      pcall(function() root.Anchored = false end)
    end
    if S.effective == "VEL" then writeRoot(false, true) else writeRoot(true, true) end
    if S.effective ~= "VEL" and not S.gentle then disableMovers() end
  end
end

-- re-apply the frame's position right before physics so the game's controller
-- and physics resolution cannot leave us at their old position
local function onStepped(t, dt)
  if not S.on then return end
  if S.effective == "CTRL3D" or S.effective == "VEL" then return end
  local root = S.root
  if root and root.Parent and S.pos then
    S.steps += 1
    writeRoot(true, true)
    if not S.gentle then disableMovers() end
  end
end

-- ===== movement remote sniffer (v6) =====
-- v5 counted the Movement* FireServer calls but never stored their payload.
-- v6 stores the raw payload, shows it in SCAN, and (SEND MOVE on + fly on)
-- forwards every MovementUpdate with our flight position / velocity in it.
local MOVEMENT_REMOTES = { MovementUpdate = true, MovementSnapshot = true, MovementCorrection = true, MovementRehandshake = true }
local function sniffName(nm)
  if type(nm) ~= "string" then return false end
  if MOVEMENT_REMOTES[nm] then return true end
  return #nm > 8 and string.find(nm, "Movement", 1, true) ~= nil
end

local function descSafe(v)
  local ok, s = pcall(descVal, v, 0)
  if ok then return tostring(s) end
  return "<" .. type(v) .. "?" .. tostring(s) .. ">"
end

local function segText(segs)
  if type(segs) ~= "table" then return "nil" end
  local parts = {}
  for i = 1, #segs do parts[i] = tostring(segs[i]) end
  return table.concat(parts, "/")
end

local function orderedKeys(tbl)
  local nums, strs = {}, {}
  for k in pairs(tbl) do
    if type(k) == "number" then nums[#nums + 1] = k
    elseif type(k) == "string" then strs[#strs + 1] = k end
  end
  if #nums > 1 then pcall(table.sort, nums) end
  if #strs > 1 then pcall(table.sort, strs) end
  local out = {}
  for _, k in ipairs(nums) do out[#out + 1] = k end
  for _, k in ipairs(strs) do out[#out + 1] = k end
  return out
end

local function collectVecs(val, segs, out, depth)
  local t = typ(val)
  if t == "Vector3" then
    out[#out + 1] = { segs = segs, val = val }
  elseif t == "CFrame" then
    out[#out + 1] = { segs = segs, val = val.Position, cf = true }
  elseif t == "table" and depth < 3 then
    for _, k in ipairs(orderedKeys(val)) do
      local ns = {}
      for i = 1, #segs do ns[i] = segs[i] end
      ns[#ns + 1] = k
      collectVecs(val[k], ns, out, depth + 1)
    end
  end
  return out
end

local function segEq(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  if #a ~= #b then return false end
  for i = 1, #a do if a[i] ~= b[i] then return false end end
  return true
end

local function setPath(val, segs, idx, newVal)
  if idx > #segs then
    local t = typ(val)
    if t == "Vector3" then return newVal end
    if t == "CFrame" then
      local ok, cf = pcall(function() return CFrame.new(newVal) * (val - val.Position) end)
      if ok then return cf end
    end
    return val
  end
  if typ(val) ~= "table" then return val end
  local k = segs[idx]
  local child = val[k]
  local nv = setPath(child, segs, idx + 1, newVal)
  if nv == child then return val end
  local copy = {}
  for kk, vv in pairs(val) do copy[kk] = vv end
  copy[k] = nv
  return copy
end

-- ===== MovementUpdate buffer decode (v7) =====
-- The server only hears where we are through MovementUpdate, and its payload is an
-- opaque Luau buffer (args: buffer, character, nil). v6 looked for a Vector3 argument
-- and found none, so nothing was sent. v7 reads the buffer as raw bytes, finds the
-- character position inside it as a float x,y,z triple, and while flying writes the
-- flight position into the buffer IN PLACE before the game fires it.
local function bufLen(b)
  if type(b) ~= "buffer" then return 0 end
  local t = type(buffer)
  if t == "table" or t == "userdata" then
    if type(buffer.len) == "function" then
      local ok, n = pcall(buffer.len, b)
      if ok and type(n) == "number" then return n end
    end
  end
  local ok2, n2 = pcall(function() return #b end)
  if ok2 and type(n2) == "number" then return n2 end
  return 0
end

local function bufHex(b, count)
  if type(b) ~= "buffer" then return "not a buffer (" .. type(b) .. ")" end
  local n = bufLen(b)
  if n == 0 then return "empty" end
  local ok, res = pcall(function()
    local t = {}
    for i = 0, math.min(n, count) - 1 do t[#t + 1] = string.format("%02x", buffer.readu8(b, i)) end
    return table.concat(t, " ")
  end)
  if ok then return res end
  return "hexErr:" .. tostring(res)
end

local function bufHasLib()
  local t = type(buffer)
  return (t == "table" or t == "userdata") and type(buffer.readf32) == "function" and type(buffer.writef32) == "function"
end

-- every f32 x,y,z triple in the buffer that sits within tol (summed abs error) of pos
local function bufFindPos32(b, pos, tol, maxOut)
  if type(b) ~= "buffer" or not pos then return nil, "no buffer/pos" end
  if not bufHasLib() then return nil, "no buffer library" end
  local rf = buffer.readf32
  local n = bufLen(b)
  if n < 12 then return nil, "len " .. tostring(n) .. " < 12" end
  local bx, by, bz = pos.X, pos.Y, pos.Z
  local found = {}
  for off = 0, n - 12 do
    local ok, x, y, z = pcall(function() return rf(b, off), rf(b, off + 4), rf(b, off + 8) end)
    if ok then
      local e = math.abs(x - bx) + math.abs(y - by) + math.abs(z - bz)
      if e <= tol then found[#found + 1] = { off = off, e = e } end
    end
  end
  if #found == 0 then return nil, "no f32 triple within " .. tostring(tol) .. " in " .. tostring(n) .. " bytes" end
  table.sort(found, function(p, q) return p.e < q.e end)
  local out = {}
  for i = 1, math.min(#found, maxOut or 6) do out[i] = found[i].off end
  return out, string.format("f32 hits=%d bestErr=%.3f", #found, found[1].e)
end

-- same for f64 triples
local function bufFindPos64(b, pos, tol, maxOut)
  if type(b) ~= "buffer" or not pos then return nil, "no buffer/pos" end
  local t = type(buffer)
  if not (t == "table" or t == "userdata") or type(buffer.readf64) ~= "function" then return nil, "no readf64" end
  local rf = buffer.readf64
  local n = bufLen(b)
  if n < 24 then return nil, "len < 24" end
  local bx, by, bz = pos.X, pos.Y, pos.Z
  local found = {}
  for off = 0, n - 24 do
    local ok, x, y, z = pcall(function() return rf(b, off), rf(b, off + 8), rf(b, off + 16) end)
    if ok then
      local e = math.abs(x - bx) + math.abs(y - by) + math.abs(z - bz)
      if e <= tol then found[#found + 1] = { off = off, e = e } end
    end
  end
  if #found == 0 then return nil, "no f64 triple" end
  table.sort(found, function(p, q) return p.e < q.e end)
  local out = {}
  for i = 1, math.min(#found, maxOut or 6) do out[i] = found[i].off end
  return out, string.format("f64 hits=%d bestErr=%.3f", #found, found[1].e)
end

local function bufPatch(b, offs, pos, wide)
  if type(b) ~= "buffer" or type(offs) ~= "table" or not pos then return 0 end
  if wide then
    local wf = buffer.writef64
    if type(wf) ~= "function" then return 0 end
    local n = bufLen(b)
    local c = 0
    for i = 1, #offs do
      local off = offs[i]
      if off >= 0 and off + 24 <= n then
        if pcall(wf, b, off, pos.X) and pcall(wf, b, off + 8, pos.Y) and pcall(wf, b, off + 16, pos.Z) then c += 1 end
      end
    end
    return c
  end
  local wf = buffer.writef32
  if type(wf) ~= "function" then return 0 end
  local n = bufLen(b)
  local c = 0
  for i = 1, #offs do
    local off = offs[i]
    if off >= 0 and off + 12 <= n then
      if pcall(wf, b, off, pos.X) and pcall(wf, b, off + 4, pos.Y) and pcall(wf, b, off + 8, pos.Z) then c += 1 end
    end
  end
  return c
end

local function bufReadTriple(b, off, wide)
  if type(b) ~= "buffer" or type(off) ~= "number" then return nil end
  if wide then
    local ok, x, y, z = pcall(function() return buffer.readf64(b, off), buffer.readf64(b, off + 8), buffer.readf64(b, off + 16) end)
    if ok then return Vector3.new(x, y, z) end
    return nil
  end
  local ok, x, y, z = pcall(function() return buffer.readf32(b, off), buffer.readf32(b, off + 4), buffer.readf32(b, off + 8) end)
  if ok then return Vector3.new(x, y, z) end
  return nil
end

-- ===== v8: REC + auto-decode of the MovementUpdate buffer =====
-- v7 learned the payload is a 16-byte buffer that holds neither an f32 nor an f64
-- position. v8 therefore measure the format: REC captures every MovementUpdate
-- buffer for ~5 seconds together with the real character position, then the
-- decoder test every bit window of the buffer for the field whose value track
-- x, y and z (linear fit). If all three are found the fields are kept in S.dec
-- and every MovementUpdate the game send while flying get the flight position
-- written into them.
local REC_TIME = 5.5
local REC_WIDTHS = { 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 22, 24 }

local function bytesOfBuf(b)
  if type(b) ~= "buffer" then return nil end
  local n = bufLen(b)
  if n <= 0 then return nil end
  local ok, t = pcall(function()
    local tb = {}
    for i = 0, n - 1 do tb[i + 1] = buffer.readu8(b, i) end
    return tb
  end)
  if ok and type(t) == "table" then return t, n end
  return nil
end

local function rowsHex(tb)
  local t = {}
  for i = 1, #tb do t[i] = string.format("%02x", tb[i]) end
  return table.concat(t)
end

-- read / write bits [o, o+w) of a byte array (LSB-first inside every byte)
local function getBits(tb, o, w)
  local v = 0
  for i = 0, w - 1 do
    local k = o + i
    local byte = tb[math.floor(k / 8) + 1] or 0
    if math.floor(byte / 2 ^ (k % 8)) % 2 == 1 then v += 2 ^ i end
  end
  return v
end

local function setBits(tb, o, w, v)
  for i = 0, w - 1 do
    local k = o + i
    local idx = math.floor(k / 8) + 1
    local m = 2 ^ (k % 8)
    local byte = tb[idx] or 0
    local has = math.floor(byte / m) % 2 == 1
    local want = math.floor(v / 2 ^ i) % 2 == 1
    if has ~= want then
      if want then tb[idx] = byte + m else tb[idx] = byte - m end
    end
  end
end

-- search every bit window for the field that track x, y, z (|r| >= 0.93)
local function analyzeRec(rows)
  local n = #rows
  if n < 8 then return nil, "too few samples (" .. n .. ")" end
  local nb = #rows[1].bytes
  if nb <= 0 or nb > 256 then return nil, "bad buffer length " .. tostring(nb) end
  local coords = { "x", "y", "z" }
  local cm, cv = {}, {}
  for c = 1, 3 do
    local s, s2 = 0, 0
    for i = 1, n do local v = rows[i][coords[c]]; s += v; s2 += v * v end
    cm[c] = s / n
    cv[c] = s2 / n - cm[c] * cm[c]
    if cv[c] < 1e-4 then cv[c] = 1e-4 end
  end
  local nbits = nb * 8
  local bits = {}
  for i = 1, n do
    local tb = rows[i].bytes
    local bi = {}
    for k = 0, nbits - 1 do
      local byte = tb[math.floor(k / 8) + 1] or 0
      bi[k] = math.floor(byte / 2 ^ (k % 8)) % 2
    end
    bits[i] = bi
  end
  local found = {}
  for wi = 1, #REC_WIDTHS do
    local w = REC_WIDTHS[wi]
    for o = 0, nbits - w do
      local s, s2 = 0, 0
      local vals = {}
      for i = 1, n do
        local bi = bits[i]
        local v = 0
        for b = 0, w - 1 do
          if bi[o + b] == 1 then v += 2 ^ b end
        end
        vals[i] = v
        s += v
        s2 += v * v
      end
      local mv = s / n
      local vv = s2 / n - mv * mv
      if vv > 1e-6 then
        for c = 1, 3 do
          local sc = 0
          for i = 1, n do sc += (vals[i] - mv) * (rows[i][coords[c]] - cm[c]) end
          sc = sc / n
          local r = sc / math.sqrt(vv * cv[c])
          if math.abs(r) >= 0.93 then
            local a = sc / cv[c]
            local b0 = mv - a * cm[c]
            local err = 0
            if math.abs(a) > 1e-9 then
              for i = 1, n do err += math.abs((vals[i] - b0) / a - rows[i][coords[c]]) end
              err = err / n
            else
              err = 999
            end
            found[#found + 1] = { o = o, w = w, c = c, r = r, a = a, b = b0, err = err, vmax = 2 ^ w - 1 }
          end
        end
      end
    end
  end
  table.sort(found, function(p, q) return math.abs(p.r) > math.abs(q.r) end)
  return found, nil
end

local function finishRec()
  S.rec.on = false
  local rows = S.rec.rows
  local lines = {}
  local function add(s) lines[#lines + 1] = tostring(s) end
  add("=== ILLEGAL FLY v8 REC ===")
  local n = #rows
  local nb = (n > 0 and #rows[1].bytes) or 0
  local span = 0
  if n >= 2 then span = rows[n].t - rows[1].t end
  add(string.format("samples=%d bytes=%d span=%.2fs", n, nb, span))
  local changed, distinct = {}, {}
  local nd = 0
  for i = 1, n do
    if not distinct[rows[i].hex] then distinct[rows[i].hex] = true; nd += 1 end
    if i > 1 then
      local a, b = rows[i - 1].bytes, rows[i].bytes
      for k = 1, math.min(#a, #b) do
        if a[k] ~= b[k] then changed[k - 1] = true end
      end
    end
  end
  local chg = {}
  for k = 0, 48 do if changed[k] then chg[#chg + 1] = tostring(k) end end
  add("distinct=" .. nd .. " changedBytes=" .. (#chg > 0 and table.concat(chg, ",") or "none"))
  local coords = { "x", "y", "z" }
  local found, ferr = analyzeRec(rows)
  local picks = {}
  if found then
    add("top fields (bits, width, coord, r, a=studs/unit, b, err studs):")
    for i = 1, math.min(#found, 18) do
      local f = found[i]
      add(string.format("  bits[%d..%d) w=%d %s r=%+.4f a=%.5f b=%.2f err=%.3f",
        f.o, f.o + f.w, f.w, coords[f.c], f.r, f.a, f.b, f.err))
    end
    local byc = { {}, {}, {} }
    for i = 1, #found do
      local f = found[i]
      if math.abs(f.r) >= 0.99 then byc[f.c][#byc[f.c] + 1] = f end
    end
    for c = 1, 3 do
      local cand = byc[c]
      if #cand > 0 then
        local minErr = cand[1].err
        for i = 2, #cand do if cand[i].err < minErr then minErr = cand[i].err end end
        local near = {}
        for i = 1, #cand do
          if cand[i].err <= minErr + 0.02 then near[#near + 1] = cand[i] end
        end
        -- widest field first: a field that hold the whole value beat a truncated one
        table.sort(near, function(p, q) return p.w > q.w end)
        for i = 1, #near do
          local f = near[i]
          local overlaps = false
          for c2 = 1, 3 do
            local p = picks[c2]
            if p and not (f.o + f.w <= p.o or p.o + p.w <= f.o) then overlaps = true end
          end
          if not overlaps then picks[c] = f; break end
        end
      end
    end
  else
    add("analyze: " .. tostring(ferr))
  end
  if picks[1] and picks[2] and picks[3] then
    S.dec = { picks[1], picks[2], picks[3] }
    add(string.format("DECODED: x=bits[%d w%d] y=bits[%d w%d] z=bits[%d w%d]  -> PATCH READY",
      picks[1].o, picks[1].w, picks[2].o, picks[2].w, picks[3].o, picks[3].w))
    S.recMsg = "DECODED - press F to fly"
  else
    S.dec = nil
    add("DECODED: no (" .. (picks[1] and "x ok" or "x -") .. " " .. (picks[2] and "y ok" or "y -") .. " " .. (picks[3] and "z ok" or "z -") .. ") -> paste this REC dump here")
    S.recMsg = "not decoded - paste clipboard"
  end
  add("rows: hex|x,y,z")
  for i = 1, math.min(n, 220) do
    local r = rows[i]
    add(string.format("%s|%.2f,%.2f,%.2f", r.hex, r.x, r.y, r.z))
  end
  local text = table.concat(lines, "\n")
  print(text)
  pcall(function() if type(setclipboard) == "function" then setclipboard(text) end end)
  pcall(function() if type(writefile) == "function" then writefile("illegal-fly-rec.txt", text) end end)
  if S.recBtn then S.recBtn.Text = "REC 5s (walk)" end
  if S.status then S.status.Text = "REC done: " .. tostring(S.recMsg) end
  return text
end

local function startRec()
  S.rec.on = true
  S.rec.rows = {}
  S.rec.t0 = os.clock()
  S.rec.untilAt = S.rec.t0 + REC_TIME
  if S.recBtn then S.recBtn.Text = "REC ... 5.5s" end
  if S.status then S.status.Text = "REC: walk + jump once (FLY must be off)" end
end

-- ===== v9: the MovementUpdate buffer format, measured from the v8 REC dump =====
-- 16-byte buffer (bytes counted from 0):
--   bytes 0-1   u16   id / sequence (the same value is repeated in bytes 14-15)
--   bytes 2-3   i16   x * 32      (1 stud = 32, so 0.03125 stud steps)
--   bytes 4-5   u16   y * 32
--   bytes 6-7   i16   z * 32
--   bytes 8-13  heading / state (not touched)
-- Fits 211 live samples to within +-0.02 studs on all three axes.
local FIXED = { s = 32, xo = 2, yo = 4, zo = 6 }

local function rd16(tb, off, signed)
  local lo = tb[off + 1] or 0
  local hi = tb[off + 2] or 0
  local v = lo + hi * 256
  if signed and v >= 32768 then v -= 65536 end
  return v
end

local function wr16(tb, off, v)
  if v < 0 then v = v + 65536 end
  tb[off + 1] = v % 256
  tb[off + 2] = math.floor(v / 256) % 256
end

local function decodeBufPos(tb)
  if not tb or #tb < 8 then return nil end
  return rd16(tb, FIXED.xo, true) / FIXED.s, rd16(tb, FIXED.yo, false) / FIXED.s, rd16(tb, FIXED.zo, true) / FIXED.s
end

-- write the flight position into the outgoing buffer (fixed codec, v9)
local function patchBuf(b, pos)
  if not pos then return nil end
  if S.pktMode == "OFF" then return nil end
  local tb = bytesOfBuf(b)
  if not tb or #tb < 8 then return nil end
  local xi = math.floor(pos.X * FIXED.s + 0.5)
  local yi = math.floor(pos.Y * FIXED.s + 0.5)
  local zi = math.floor(pos.Z * FIXED.s + 0.5)
  if xi > 32767 then xi = 32767 elseif xi < -32768 then xi = -32768 end
  if yi < 0 then yi = 0 elseif yi > 65535 then yi = 65535 end
  if zi > 32767 then zi = 32767 elseif zi < -32768 then zi = -32768 end
  local ok = pcall(function()
    wr16(tb, FIXED.xo, xi)
    wr16(tb, FIXED.yo, yi)
    wr16(tb, FIXED.zo, zi)
    -- v18: the FULL motion block, decoded from the v8 REC rows (211 real packets):
    --   b9,b11 = horizontal move direction x 20 (signed i8 each; e.g. 08 00 12 = 0.4,0,0.9)
    --   b10    = vertical speed x 2 studs/s (signed i8; the jump rows went 56 .. 0 .. -58)
    --   b14    = 0 grounded, 1 rising fast (vy > 8), 2 airborne (REC: 0 / 1 / 2)
    --   b12,b13 stay the game's own (yaw/pitch-ish; the REC rows showed them tracking the aim)
    -- While FLY is on the game's controller is suspended, so these bytes would say
    -- "standing still on the ground" while the position says otherwise -> the server
    -- ignored it (v15/v17 scans: corr=0, root snapped back every frame).
    local pm = S.pktMode or "POS"
    local am, ab = S.airMask, S.airBytes
    local function s8(v)
      if v >= 0 then v = math.floor(v + 0.5) else v = -math.floor(-v + 0.5) end
      if v > 127 then v = 127 elseif v < -128 then v = -128 end
      return v % 256
    end
    local above = (S.groundY and pos.Y > S.groundY + 0.25) or math.abs(S.netVY or 0) > 2
    -- v21: write the motion block on EVERY packet while flying (AUTO or FULL). v20's
    -- AUTO skipped it below ground + 0.35, so the packet still said "standing still
    -- on the ground" while the position said otherwise and the server pinned y down.
    if pm == "VERT" and #tb >= 16 then
      -- v24: only the vertical-speed byte (the REC jump rows went 56 .. 0 .. -58 = vy x2)
      tb[10] = s8((S.netVY or 0) * 2)
    end
    if pm == "AIR" and #tb >= 16 then
      -- v27: position + ONLY the vertical state (b9 = vy x2, b13 = 0 grounded / 1 rising / 2 falling)
      -- leaves the horizontal stick bytes (b8/b10) exactly as the game wrote them
      local vy = S.netVY or 0
      tb[10] = s8(vy * 2)
      if S.groundY and pos.Y > S.groundY + 0.3 then
        tb[14] = (vy > 1) and 1 or 2
      else
        tb[14] = 0
      end
    end
    if (pm == "FULL" or (pm == "AUTO" and above)) and #tb >= 16 then
      local vy = S.netVY or 0
      local dx, dz = S.netDirX or 0, S.netDirZ or 0
      -- the stream move along its direction at S.netMax; the game itself send the
      -- stick as 1.0 x 20, so scale by how fast the stream is really going
      local stick = math.clamp((S.netSpeedH or 0) / 25.6, 0, 1.5)
      if stick < 0.05 then stick = 0 end
      tb[9] = s8(dx * stick * 20)
      tb[11] = s8(dz * stick * 20)
      tb[10] = s8(vy * 2)
      local airb = above
      tb[14] = (not airb) and 0 or ((vy > 8) and 1 or 2)
    end
    S.patchSt = string.format("%s %d %d %d %d %d %d", pm, tb[9], tb[10], tb[11], tb[12], tb[13], tb[14])
  end)
  if not ok then return nil end
  if rd16(tb, FIXED.xo, true) ~= xi or rd16(tb, FIXED.yo, false) ~= yi or rd16(tb, FIXED.zo, true) ~= zi then
    return nil
  end
  local okN, nb = pcall(function()
    local nbuf = buffer.create(#tb)
    for i = 1, #tb do buffer.writeu8(nbuf, i - 1, tb[i]) end
    return nbuf
  end)
  if okN and nb then return nb end
  return nil
end

-- v11: build a MovementUpdate packet from the last template the game sent, with our
-- position (and the learned airborne state) written in, and fire it ourselves. Used
-- only when the game's own loop stop sending while its controller is suspended.
local function buildSelfBuf(p)
  local tb = S.lastBuf
  if not tb or #tb < 8 or not p then return nil end
  local out = nil
  local ok = pcall(function()
    local nb = buffer.create(#tb)
    for i = 1, #tb do buffer.writeu8(nb, i - 1, tb[i]) end
    local xi = math.floor(p.X * FIXED.s + 0.5)
    local yi = math.floor(p.Y * FIXED.s + 0.5)
    local zi = math.floor(p.Z * FIXED.s + 0.5)
    if xi > 32767 then xi = 32767 elseif xi < -32768 then xi = -32768 end
    if yi < 0 then yi = 0 elseif yi > 65535 then yi = 65535 end
    if zi > 32767 then zi = 32767 elseif zi < -32768 then zi = -32768 end
    buffer.writeu16(nb, FIXED.xo, xi % 65536)
    buffer.writeu16(nb, FIXED.yo, yi)
    buffer.writeu16(nb, FIXED.zo, zi % 65536)
    S.selfSeq = ((S.selfSeq or 0) + 1) % 65536
    buffer.writeu16(nb, 0, S.selfSeq)
    if #tb >= 16 then buffer.writeu16(nb, 14, S.selfSeq) end
    local am, ab = S.airMask, S.airBytes
    if am and ab and #tb >= 16 then
      for i = 1, 6 do
        if am[i] then buffer.writeu8(nb, 7 + i, ab[i]) end
      end
    end
    out = nb
  end)
  if ok then return out end
  return nil
end

S.selfSendTick = function(now)
  if not S.on or S.effective == "CTRL3D" then return end
  if now - (S.lastPktAt or 0) < 0.25 then return end
  if now - (S.selfAt or 0) < 0.03 then return end
  local remote, root = S.selfRemote, S.root
  if not remote or not root or not root.Parent then return end
  local p = S.netPos or S.pos
  if not p then return end
  local nb = buildSelfBuf(p)
  if not nb then return end
  S.selfAt = now
  S.inSelf = true
  local ok, err = pcall(function() remote:FireServer(nb, root.Parent, nil) end)
  S.inSelf = false
  if ok then S.selfSent = (S.selfSent or 0) + 1 else S.selfErr = tostring(err) end
end

local function capturePacket(nm, ...)
  local packed = table.pack(...)
  S.sniffCount += 1
  S.sniffBy[nm] = (S.sniffBy[nm] or 0) + 1
  local root = S.root
  if not root then
    local okR, rr = pcall(getRig)
    if okR then root = rr end
  end
  local capPos, capVel = nil, nil
  if root and root.Parent then
    local okP, p = pcall(function() return root.Position end)
    if okP then capPos = p end
    local okV, v = pcall(function() return root.AssemblyLinearVelocity end)
    if okV then capVel = v end
  end
  S.lastNm = nm
  S.lastN = packed.n
  S.lastPos = capPos
  S.lastVel = capVel
  -- v8: end the REC window even if the game stop sending
  if S.rec.on and os.clock() >= S.rec.untilAt then pcall(finishRec) end
  -- v7/v8: MovementUpdate's payload is a raw buffer
  if nm == "MovementUpdate" and packed.n >= 1 then
    local b = packed[1]
    if typ(b) == "buffer" then
      S.bufSeen += 1
      S.bufLen = bufLen(b)
      -- v11: keep the game's own packet (bytes + time) so we can keep firing
      -- MovementUpdate ourselves if its loop stop while the controller is suspended
      if not S.inSelf then
        S.lastPktAt = os.clock()
        local ctb = bytesOfBuf(b)
        if ctb and #ctb >= 8 and #ctb <= 64 then
          local cp = {}
          for i = 1, #ctb do cp[i] = ctb[i] end
          S.lastBuf = cp
          -- v12: learn the AIRBORNE state bytes (bytes 8-13) while FLY is off.
          -- v11 never got here (S.hum was nil until flying started) - find the
          -- humanoid from the root instead and remember the standing ground Y.
          if (not S.on) and #ctb >= 16 then
            local humL = S.hum
            if not humL and root and root.Parent then
              local okH, hh = pcall(function() return root.Parent:FindFirstChildOfClass("Humanoid") end)
              if okH then humL = hh end
            end
            if humL then
              local okF, fm = pcall(function() return humL.FloorMaterial end)
              if okF then
                local air = false
                if fm ~= nil then
                  air = (fm == Enum.Material.Air)
                elseif capPos then
                  air = (capPos.Y > (S.groundY or capPos.Y) + 1.0)
                end
                local st = { ctb[9], ctb[10], ctb[11], ctb[12], ctb[13], ctb[14] }
                if air then
                  if S.gState then
                    local mask, any = {}, false
                    for i = 1, 6 do
                      if st[i] ~= S.gState[i] then mask[i] = true; any = true end
                    end
                    S.airHits = (S.airHits or 0) + 1
                    if any then S.airMask, S.airBytes = mask, st end
                  end
                else
                  S.gState = st
                  S.gHits = (S.gHits or 0) + 1
                  if capPos then S.groundY = capPos.Y end
                end
              end
            end
          end
        end
      end
      -- v8 REC: store this buffer together with the real character position
      if S.rec.on and #S.rec.rows < 400 then
        local tb = bytesOfBuf(b)
        if tb and capPos then
          S.rec.rows[#S.rec.rows + 1] = {
            bytes = tb, hex = rowsHex(tb),
            x = capPos.X, y = capPos.Y, z = capPos.Z,
            t = os.clock(),
          }
        end
      end
      -- v9: check the fixed codec against the real position while not flying
      if capPos and not S.on then
        local tv = bytesOfBuf(b)
        if tv and #tv >= 8 then
          local dx, dy, dz = decodeBufPos(tv)
          if dx then
            local e = math.abs(dx - capPos.X) + math.abs(dy - capPos.Y) + math.abs(dz - capPos.Z)
            S.codecErr = e
            if e < 0.5 then S.codecOk += 1 else S.codecBad += 1 end
          end
        end
      end
      -- v10 FLY: rewrite the outgoing buffer with the stream position (the one
      -- the local root already carry, so the packet change is 0-1 stud)
      if S.on and (S.netPos or S.pos) then
        local nb = patchBuf(b, S.netPos or S.pos)
        if nb then
          S.bufPatched += 1
          S.patchPos = S.netPos or S.pos
          local out = { n = packed.n }
          out[1] = nb
          for i = 2, packed.n do out[i] = packed[i] end
          return out
        end
      end
      if not S.bufHex then S.bufHex = bufHex(b, 110) end
      if (not S.bufOffs) and (not S.dec) and capPos then
        S.bufPk += 1
        if S.bufPk % 5 == 1 then
          local offs, info = bufFindPos32(b, capPos, 3, 6)
          if offs then
            S.bufOffs, S.bufWide = offs, false
            print("[IllegalFly] MovementUpdate position offset(s) = " .. table.concat(offs, ",") .. " (" .. tostring(info) .. ")")
          else
            local offs64, info64 = bufFindPos64(b, capPos, 3, 6)
            if offs64 then
              S.bufOffs, S.bufWide = offs64, true
              print("[IllegalFly] MovementUpdate position offset(s) [f64] = " .. table.concat(offs64, ",") .. " (" .. tostring(info64) .. ")")
            else
              S.bufErr = tostring(info) .. " / " .. tostring(info64)
            end
          end
        end
      end
      if S.bufOffs and (not S.dec) and S.on and S.pos and S.bufPatchOn and S.effective ~= "CTRL3D" then
        local done = bufPatch(b, S.bufOffs, S.pos, S.bufWide)
        S.bufLast = done
        if done > 0 then S.bufPatched += 1 end
      end
    end
  end
  if #S.samples < 4 then
    local sm = { nm = nm, n = packed.n, at = os.clock(), pos = capPos, vel = capVel, args = packed }
    local okC, vecs = pcall(collectVecs, packed, {}, {}, 0)
    sm.vecs = (okC and type(vecs) == "table") and vecs or {}
    S.samples[#S.samples + 1] = sm
  end
  -- learn which vector slot is the position / velocity from a normal (not flying) packet
  if (not S.slotPos) and (not S.on) and capPos then
    local okC, vecs = pcall(collectVecs, packed, {}, {}, 0)
    if okC and type(vecs) == "table" then
      local best, bestD = nil, 8
      local bestV, bestDV = nil, 2
      for _, vv in ipairs(vecs) do
        local d = (vv.val - capPos).Magnitude
        if d < bestD then bestD = d; best = vv end
        if capVel then
          local dv = (vv.val - capVel).Magnitude
          if capVel.Magnitude > 0.5 and dv < bestDV then bestDV = dv; bestV = vv end
        end
      end
      if best then S.slotPos = best.segs end
      if bestV and (not best or not segEq(bestV.segs, best.segs)) then
        S.slotVel = bestV.segs
      elseif best then
        -- no velocity match (it was ~0 while standing): take the other near-zero vector
        local alt, altM = nil, 2
        for _, vv in ipairs(vecs) do
          if not segEq(vv.segs, best.segs) then
            local m = vv.val.Magnitude
            if m < altM then altM = m; alt = vv end
          end
        end
        if alt then S.slotVel = alt.segs end
      end
    end
  end
  -- forward the packet with our flight position while flying + SEND on
  if S.send and S.on and S.pos and nm == "MovementUpdate" then
    local okC, vecs = pcall(collectVecs, packed, {}, {}, 0)
    if okC and type(vecs) == "table" and S.slotPos then
      local hasPos, hasVel = false, false
      for _, vv in ipairs(vecs) do
        if segEq(vv.segs, S.slotPos) then hasPos = true end
        if S.slotVel and segEq(vv.segs, S.slotVel) then hasVel = true end
      end
      if hasPos then
        local args = {}
        for i = 1, packed.n do args[i] = packed[i] end
        local function applySlot(slot, value)
          if type(slot) ~= "table" or #slot < 1 then return end
          local idx = slot[1]
          if type(idx) ~= "number" then return end
          if #slot == 1 then
            local tt = typ(args[idx])
            if tt == "Vector3" then
              args[idx] = value
            elseif tt == "CFrame" then
              local ok2, cf = pcall(function() return CFrame.new(value) * (args[idx] - args[idx].Position) end)
              if ok2 then args[idx] = cf end
            end
          else
            local segs = {}
            for i = 2, #slot do segs[#segs + 1] = slot[i] end
            args[idx] = setPath(args[idx], segs, 1, value)
          end
        end
        applySlot(S.slotPos, S.pos)
        if hasVel and S.slotVel then applySlot(S.slotVel, S.vel or ZERO) end
        S.sentMove += 1
        local out = { n = packed.n }
        for i = 1, packed.n do out[i] = args[i] end
        return out
      end
    end
  end
  return nil
end

local function recordInbound(nm, packed)
  local parts = {}
  local n = packed.n
  if n > 10 then n = 10 end
  for i = 1, n do parts[i] = descSafe(packed[i]) end
  S.inbound[#S.inbound + 1] = tostring(nm) .. " <- (" .. tostring(packed.n) .. "): " .. table.concat(parts, " | ")
end

-- v12: what the SERVER say about us - corrections, snapshots, our own echo.
-- The v11 scan showed MovementCorrection arrives as (Character | x,y,z, r00..r22)
-- for OUR character; v11 compared the Instance to the Player object so mine was
-- always false and the server's position was never seen.
local function scanSrvInbound(nm, packed)
  local mine = false
  local pos = nil
  local ch = LP and LP.Character
  local hasInst = false
  for i = 1, math.min(packed.n, 8) do
    local v = packed[i]
    local tv = typ(v)
    if v == LP then mine = true; hasInst = true
    elseif ch and v == ch then mine = true; hasInst = true
    elseif tv == "Instance" then
      hasInst = true
      local okI, isMine = pcall(function() return ch ~= nil and (v == ch or v:IsDescendantOf(ch)) end)
      if okI and isMine then mine = true end
    end
    if tv == "buffer" then
      local tb = bytesOfBuf(v)
      if tb and #tb >= 8 then
        local dx, dy, dz = decodeBufPos(tb)
        if dx then pos = Vector3.new(dx, dy, dz) end
      end
    elseif tv == "Vector3" then
      pos = v
    end
  end
  -- MovementCorrection payload: Instance, then the CFrame components (x,y,z first)
  if nm == "MovementCorrection" and (not pos) and packed.n >= 4 then
    local a, b, c = packed[2], packed[3], packed[4]
    if type(a) == "number" and type(b) == "number" and type(c) == "number" then
      pos = Vector3.new(a, b, c)
    end
  end
  -- v16: the real payload is Instance + ONE list of 12 numbers (x,y,z then a 3x3
  -- rotation), so the 3-number check above never matched and every server
  -- correction was thrown away (v15 scan: CORR mine=true pos=nil, srvApplied=0).
  if nm == "MovementCorrection" and (not pos) and packed.n >= 2 then
    local a2 = packed[2]
    if type(a2) == "table" then
      local x, y, z = a2[1], a2[2], a2[3]
      if x == nil then x, y, z = a2.x, a2.y, a2.z end
      if type(x) == "number" and type(y) == "number" and type(z) == "number" then pos = Vector3.new(x, y, z) end
    elseif typ(a2) == "CFrame" then
      local okP, p2 = pcall(function() return a2.Position end)
      if okP and p2 then pos = p2 end
    end
  end
  local corrMine = mine or (nm == "MovementCorrection" and not hasInst)
  if nm == "MovementCorrection" then
    S.srvCorr += 1
    if pos and corrMine then S.srvPos, S.srvAt, S.srvSeq = pos, os.clock(), (S.srvSeq or 0) + 1 end
    if #S.srvLines < 10 then
      local parts = {}
      for i = 1, math.min(packed.n, 6) do parts[i] = descSafe(packed[i]) end
      S.srvLines[#S.srvLines + 1] = "CORR mine=" .. tostring(corrMine) .. " pos=" .. (pos and tostring(pos) or "nil") .. " args=" .. table.concat(parts, " | ")
    end
  elseif mine then
    if nm == "MovementSnapshot" then S.srvSnap += 1 elseif nm == "MovementUpdate" then S.srvEcho += 1 end
    if pos then S.srvEchoPos = pos end
    if #S.srvLines < 10 then S.srvLines[#S.srvLines + 1] = nm .. " me pos=" .. (pos and tostring(pos) or "nil") end
  end
end

local function installSniff()
  if S.sniffHooked then return end
  S.sniffHooked = true
  local wrap = (type(newcclosure) == "function" and newcclosure) or function(f) return f end
  local old = nil
  local hookFn = function(selfObj, ...)
    if not S.inHook then
      local okM, method = pcall(function() return getnamecallmethod() end)
      if okM and method == "FireServer" then
        local okN, nm = pcall(function() return selfObj and selfObj.Name end)
        if okN and sniffName(nm) then
          if nm == "MovementUpdate" and not S.selfRemote then S.selfRemote = selfObj end
          S.inHook = true
          local okC, replaced = pcall(capturePacket, nm, ...)
          S.inHook = false
          if not okC then
            S.sniffErr = tostring(replaced)
          elseif replaced then
            return old(selfObj, table.unpack(replaced, 1, replaced.n))
          end
        end
      end
    end
    return old(selfObj, ...)
  end
  local okH, errH = pcall(function()
    if type(hookmetamethod) == "function" then
      old = hookmetamethod(game, "__namecall", wrap(hookFn))
    elseif type(getrawmetatable) == "function" then
      local mt = getrawmetatable(game)
      old = mt.__namecall
      if type(setreadonly) == "function" then pcall(setreadonly, mt, false) end
      mt.__namecall = wrap(hookFn)
      if type(setreadonly) == "function" then pcall(setreadonly, mt, true) end
    else
      error("no hookmetamethod / getrawmetatable")
    end
  end)
  if not okH or type(old) ~= "function" then
    S.sniffErr = tostring(errH)
    S.sniffHooked = false
    return
  end
  -- what the server sends back on the movement remotes
  pcall(function()
    local seen = 0
    local okAll, desc = pcall(function() return RS:GetDescendants() end)
    if not okAll or type(desc) ~= "table" then return end
    for _, d in ipairs(desc) do
      if (d:IsA("RemoteEvent") or d:IsA("UnreliableRemoteEvent")) and sniffName(d.Name) then
        seen += 1
        local nm = d.Name
        pcall(function()
          d.OnClientEvent:Connect(function(...)
            local packed = table.pack(...)
            pcall(scanSrvInbound, nm, packed)
            if #S.inbound >= 8 then return end
            local okR, errR = pcall(recordInbound, nm, packed)
            if not okR then S.sniffErr = "in:" .. tostring(errR) end
          end)
        end)
      end
    end
    S.inboundHooked = seen
  end)
end

-- ===== scan =====
local function doScan()
  local out = {}
  local function add(s) out[#out + 1] = tostring(s) end
  add("=== ILLEGAL FLY v27 SCAN ===")
  local root, hum = getRig()
  if not root then add("no character / alive rig right now") end
  if root then
    local char = root.Parent
    add("root=" .. root.Name .. " anchored=" .. tostring(root.Anchored) .. " massless=" .. tostring(root.Massless) .. " owner=" .. tostring(S.owner))
    add("rootPos=" .. tostring(root.Position) .. " netPos=" .. tostring(S.netPos) .. " target=" .. tostring(S.pos) .. " patchedTo=" .. tostring(S.patchPos))
    add("flyOn=" .. tostring(S.on) .. " susp=" .. tostring(S.susp) .. " cmDisabled=" .. tostring(S.cmOff) .. " sniffHooked=" .. tostring(S.sniffHooked) .. " sniffErr=" .. tostring(S.sniffErr or "none"))
    local okNO, errNO = pcall(function()
      local o = root:GetNetworkOwner()
      add("GetNetworkOwner=" .. tostring(o and o.Name or "nil (no owner / server)"))
    end)
    if not okNO then add("GetNetworkOwner error: " .. tostring(errNO)) end
    pcall(function()
      local cm = root.Parent and root.Parent:FindFirstChild("ControllerManager")
      if cm then
        local parts = {}
        for _, d in ipairs(cm:GetChildren()) do
          local en = "?"
          pcall(function() en = tostring(d.Enabled) end)
          parts[#parts + 1] = d.Name .. "(" .. d.ClassName .. ",Enabled=" .. en .. ")"
        end
        local cen = "?"
        pcall(function() cen = tostring(cm.Enabled) end)
        add("ControllerManager(Enabled=" .. cen .. ") children: " .. table.concat(parts, ", "))
      else
        add("ControllerManager: none in character")
      end
    end)
    if hum then
      add("humanoid: platformStand=" .. tostring(hum.PlatformStand) .. " walkspeed=" .. tostring(hum.WalkSpeed) .. " state=" .. tostring(hum:GetState()) .. " rootPart=" .. tostring(hum.RootPart and hum.RootPart.Name))
    end
    if char then
      local counts, movers = {}, {}
      local ok, desc = pcall(function() return char:GetDescendants() end)
      if ok and desc then
        for _, d in ipairs(desc) do
          counts[d.ClassName] = (counts[d.ClassName] or 0) + 1
          if MOVER_CLASSES[d.ClassName] then movers[#movers + 1] = d:GetFullName() .. "(" .. d.ClassName .. ") enabled=" .. tostring(d.Enabled) end
        end
        local names = {}
        for k in pairs(counts) do names[#names + 1] = k .. "x" .. counts[k] end
        table.sort(names)
        add("char classes: " .. table.concat(names, ", "))
      end
      add("movers(" .. #movers .. "): " .. table.concat(movers, "; "))
    end
  end
  add("gravity=" .. tostring(Workspace.Gravity))
  local ctrl = getControllers()
  if ctrl then
    local keys = {}
    for k, v in pairs(ctrl) do keys[#keys + 1] = tostring(k) .. ":" .. typ(v) end
    table.sort(keys)
    add("CharacterControllers keys(" .. #keys .. "): " .. table.concat(keys, ", "))
    local subs = {}
    for k, v in pairs(ctrl) do
      if type(v) == "table" and v ~= ctrl then
        local sub, n = {}, 0
        for k2, v2 in pairs(v) do
          n = n + 1
          if n <= 25 then sub[#sub + 1] = tostring(k2) .. ":" .. typ(v2) end
        end
        subs[#subs + 1] = "." .. tostring(k) .. "{" .. table.concat(sub, ", ") .. "}"
      end
    end
    add(table.concat(subs, " | "))
  else
    add("CharacterControllers: NOT FOUND or require failed")
  end
  local remotes = RS:FindFirstChild("Remotes")
  if remotes then
    local n, all = 0, {}
    local ok, desc = pcall(function() return remotes:GetDescendants() end)
    if ok and desc then
      for _, d in ipairs(desc) do
        if d:IsA("RemoteEvent") or d:IsA("UnreliableRemoteEvent") or d:IsA("RemoteFunction") then
          n = n + 1
          if n <= 80 then all[#all + 1] = d.Name end
        end
      end
    end
    add("remotes(" .. n .. "): " .. table.concat(all, ", "))
  else
    add("Remotes: not found")
  end
  do
    local by = {}
    for k, v in pairs(S.sniffBy) do by[#by + 1] = k .. "x" .. tostring(v) end
    table.sort(by)
    add("sniff total=" .. tostring(S.sniffCount) .. " byRemote=" .. table.concat(by, ", ") .. " err=" .. tostring(S.sniffErr or "none") .. " inboundRemotes=" .. tostring(S.inboundHooked))
    add("SEND=" .. tostring(S.send) .. " sent=" .. tostring(S.sentMove) .. " slotPos=" .. segText(S.slotPos) .. " slotVel=" .. segText(S.slotVel))
  add("v18 susp=" .. tostring(S.susp) .. " gentle=" .. tostring(S.gentle) .. " selfSent=" .. tostring(S.selfSent or 0) .. " pktAge=" .. string.format("%.2f", os.clock() - (S.lastPktAt or 0)) .. " selfRemote=" .. tostring(S.selfRemote ~= nil) .. " selfErr=" .. tostring(S.selfErr or "none"))
  local maskTxt = "none"
  if S.airMask then
    maskTxt = ""
    for i = 1, 6 do maskTxt = maskTxt .. (S.airMask[i] and "1" or "0") end
  end
  add("v18 STATE: groundY=" .. tostring(S.groundY) .. " ball=" .. (S.ballDist and string.format("%.0f", S.ballDist) or "nil") .. " gHits=" .. tostring(S.gHits or 0) .. " airHits=" .. tostring(S.airHits or 0) .. " g=" .. (S.gState and table.concat(S.gState, ",") or "nil") .. " air=" .. (S.airBytes and table.concat(S.airBytes, ",") or "nil") .. " mask=" .. maskTxt)
    add("PATCHST v27: mode=" .. tostring(S.pktMode) .. " airFlag=" .. tostring(S.airFlag) .. " netVY=" .. string.format("%.1f", S.netVY or 0) .. " dir=" .. string.format("%.2f,%.2f", S.netDirX or 0, S.netDirZ or 0) .. " bytes 9-14 [" .. tostring(S.patchSt or "nil") .. "] camOff=" .. tostring(S.camOff) .. " standOff=" .. tostring(S.standOff) .. " floorY=" .. tostring(S.floorYAt(root)))
    add("BUF len=" .. tostring(S.bufLen) .. " seen=" .. tostring(S.bufSeen) .. " offs=" .. (S.bufOffs and (table.concat(S.bufOffs, ",") .. (S.bufWide and " (f64)" or " (f32)")) or "-") .. " patchedPkts=" .. tostring(S.bufPatched) .. " lastDone=" .. tostring(S.bufLast) .. " err=" .. tostring(S.bufErr or "none"))
    if S.bufHex then add("  bufHex: " .. S.bufHex) end
    add("CODEC v9 fixed: i16 x@2 u16 y@4 i16 z@6 scale=32 | live ok=" .. tostring(S.codecOk) .. " bad=" .. tostring(S.codecBad) .. " err=" .. string.format("%.3f", S.codecErr or 0) .. " | patched=" .. tostring(S.bufPatched) .. " rec=" .. tostring(S.rec.on) .. " rows=" .. tostring(#S.rec.rows))
    add("STREAM v27: netMax=" .. string.format("%.0f", S.netMax or 0) .. " netPos=" .. tostring(S.netPos) .. " target=" .. tostring(S.pos) .. " rootFights=" .. tostring(S.netReverts) .. " maxGap=" .. string.format("%.1f", S.maxGap or 0) .. " srvApplied=" .. tostring(S.srvApplied or 0) .. " srvLag=" .. string.format("%.1f", S.srvLag or 0) .. " sent=" .. tostring(S.netSent) .. " tp=" .. tostring(S.tpCount or 0) .. " teach=" .. tostring(S.teach) .. " airTried=" .. tostring(S.airTried) .. " adaptCut=" .. tostring(S.adaptCut or 0) .. " anch=" .. tostring(root and root.Anchored) .. "/" .. tostring(S.anchorFly) .. " pulls=" .. tostring(S.pulls or 0) .. " lastPull=" .. tostring(S.lastPull) .. " anchLost=" .. tostring(S.anchLost or 0) .. " anchHeld=" .. tostring(S.anchHeld or 0) .. " anchSet=" .. tostring(S.anchSet or 0))
    add("SERVER view: corr=" .. tostring(S.srvCorr) .. " snapMe=" .. tostring(S.srvSnap) .. " echoMe=" .. tostring(S.srvEcho) .. " lastSrvPos=" .. tostring(S.srvPos) .. " delta=" .. string.format("%.2f", (S.srvPos and S.netPos) and (S.srvPos - S.netPos).Magnitude or 0))
    for i = 1, #S.srvLines do add("  " .. S.srvLines[i]) end
    for i = 1, #S.samples do
      local sm = S.samples[i]
      add("  sample " .. i .. " " .. tostring(sm.nm) .. " n=" .. tostring(sm.n) .. " capPos=" .. (sm.pos and tostring(sm.pos) or "nil") .. " capVel=" .. (sm.vel and tostring(sm.vel) or "nil"))
      local parts = {}
      for j = 1, math.min(sm.n, 12) do parts[j] = descSafe(sm.args[j]) end
      add("    args: " .. table.concat(parts, " | "))
      if sm.vecs then
        for j = 1, math.min(#sm.vecs, 12) do
          local vv = sm.vecs[j]
          local dTxt = sm.pos and string.format("dRoot=%.1f", (vv.val - sm.pos).Magnitude) or "dRoot=?"
          local vTxt = sm.vel and string.format(" dVel=%.1f", (vv.val - sm.vel).Magnitude) or ""
          add("    vec[" .. j .. "] " .. segText(vv.segs) .. (vv.cf and " (CFrame)" or "") .. " = " .. tostring(vv.val) .. " " .. dTxt .. vTxt)
        end
      end
    end
    if #S.samples == 0 then add("  (no Movement* FireServer captured yet - walk around for a second, then SCAN again)") end
    if #S.inbound > 0 then
      add("  inbound samples:")
      for i = 1, #S.inbound do add("    in: " .. S.inbound[i]) end
    end
  end
  local text = table.concat(out, "\n")
  print(text)
  pcall(function() if type(setclipboard) == "function" then setclipboard(text) end end)
  pcall(function() if type(writefile) == "function" then writefile("illegal-fly-scan.txt", text) end end)
  if S.status then S.status.Text = "SCAN done - copied to clipboard" end
  return text
end

-- ===== toggle / stop =====
local refreshUi

setFly = function(on)
  on = on and true or false
  if S.on == on then return end
  if on then
    local root, hum = getRig()
    if not root then
      if S.status then S.status.Text = "no character yet - spawn first" end
      return
    end
    -- v15: no "teach jump" gate on the first F. The game block the native jump
    -- (CharacterControllers.SetNativeJumpBlocked), so the gate never learned the air
    -- bytes (airHits=0) and just made the first F do nothing for a second.
    S.teach = false
    S.on = true
    initRig(root, hum)
  else
    S.on = false
    local root, hum = S.root, S.hum
    if (not root) or (not root.Parent) then
      local rS, hS = getRig()
      if rS then root, hum = rS, hS end
    end
    if root and root.Parent then
      -- v15: put the character back on top of the real floor (raycast) instead of a
      -- stale Y from the spawn.
      pcall(function()
        local fy = S.floorYAt(root)
        local off = S.standOff or 3.94
        local want = fy and (fy + off + 0.05) or (((S.groundY or root.Position.Y)) + 0.3)
        if root.Position.Y < want - 0.2 then
          root.CFrame = CFrame.new(Vector3.new(root.Position.X, want, root.Position.Z))
        end
      end)
      if S.unanchorRig then pcall(S.unanchorRig, root) end
      pcall(function() root.Anchored = false end)
      pcall(function() root:SetNetworkOwnershipAuto() end)
      pcall(function() root.AssemblyLinearVelocity = ZERO end)
      pcall(function() root.AssemblyAngularVelocity = ZERO end)
    end
    if hum then
      pcall(function() hum.PlatformStand = false end)
      pcall(function()
        if hum.FloorMaterial == Enum.Material.Air then hum:ChangeState(Enum.HumanoidStateType.Freefall)
        else hum:ChangeState(Enum.HumanoidStateType.Running) end
      end)
      pcall(function() hum.Jump = true end)
    end
    local ctrl = S.ctrl
    if ctrl and root and type(ctrl.SetMoveCommand) == "function" then pcall(ctrl.SetMoveCommand, root.Parent, ZERO) end
    if ctrl and root and type(ctrl.Resume) == "function" then pcall(ctrl.Resume, root.Parent) end
    if root then pcall(function()
      local char = root.Parent
      local cm = char and char:FindFirstChild("ControllerManager")
      if cm then
        for _, d in ipairs(cm:GetChildren()) do
          pcall(function() d.Enabled = true end)
          pcall(function() d.Active = true end)
        end
        pcall(function() cm.Enabled = true end)
      end
    end) end
    S.anchorFly = false
    S.root, S.hum, S.pos, S.vel, S.rot, S.lastWrite = nil, nil, nil, nil, nil, nil
    S.camOff = nil
  end
  if refreshUi then refreshUi() end
  S.lastUi = 0
  pushUi(os.clock())
end

local function cycleMode()
  local idx = 1
  for i, m in ipairs(MODES) do if m == S.mode then idx = i end end
  S.mode = MODES[(idx % #MODES) + 1]
  S.autoSwitched = false
  S.fightsAtMark = S.fights
  S.markAt = os.clock()
  S.suspAt = 0
  S.resumeAt = 0
  saveCfg()
  if refreshUi then refreshUi() end
end

local function stopAll()
  pcall(function() setFly(false) end)
  pcall(freeRig)
  for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
  S.conns = {}
  if RunService.UnbindFromRenderStep then pcall(function() RunService:UnbindFromRenderStep("IllegalFlyStep") end) end
  if S.gui then pcall(function() S.gui:Destroy() end) end
  S.gui = nil
  S.status, S.diag, S.flyBtn, S.autoBtn, S.lookBtn, S.modeBtn, S.spdLabel, S.smLabel = nil, nil, nil, nil, nil, nil, nil
  S.sendBtn = nil
  if genv.IllegalFlyStop == stopAll then genv.IllegalFlyStop = nil end
end

-- ===== UI =====
local function mkBtn(parent, text, x, y, w, h, size)
  local b = Instance.new("TextButton")
  b.AutoButtonColor = true
  b.BackgroundColor3 = COL_OFF
  b.BorderSizePixel = 0
  b.TextColor3 = COL_TXT
  b.Font = Enum.Font.GothamBold
  b.TextSize = size or 13
  b.Text = text
  b.Position = UDim2.new(0, x, 0, y)
  b.Size = UDim2.new(0, w, 0, h)
  b.Parent = parent
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, 6)
  c.Parent = b
  return b
end

local function buildUi()
  local pg = LP:FindFirstChildOfClass("PlayerGui")
  if not pg then
    local ok, res = pcall(function() return LP:WaitForChild("PlayerGui", 5) end)
    pg = ok and res or nil
  end
  if not pg then return end

  local g = Instance.new("ScreenGui")
  g.Name = "IllegalFlyGui"
  g.ResetOnSpawn = false
  g.IgnoreGuiInset = true
  g.DisplayOrder = 60
  g.Parent = pg
  S.gui = g

  local f = Instance.new("Frame")
  f.Name = "Panel"
  f.BackgroundColor3 = COL_BG
  f.BackgroundTransparency = 0.08
  f.BorderSizePixel = 0
  f.Position = UDim2.new(0, 8, 0, 400)
  f.Size = UDim2.new(0, 236, 0, 534)
  f.Active = true
  f.Parent = g
  local fc = Instance.new("UICorner")
  fc.CornerRadius = UDim.new(0, 10)
  fc.Parent = f

  local title = Instance.new("TextLabel")
  title.BackgroundTransparency = 1
  title.TextColor3 = COL_TXT
  title.Font = Enum.Font.GothamBlack
  title.TextSize = 14
  title.Text = "ILLEGAL FLY  v27"
  title.Position = UDim2.new(0, 10, 0, 6)
  title.Size = UDim2.new(0, 216, 0, 20)
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.Parent = f

  do
    local dragging, dragStart, startPos = false, nil, nil
    title.InputBegan:Connect(function(input)
      if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = f.Position
        input.Changed:Connect(function()
          if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
      end
    end)
    UIS.InputChanged:Connect(function(input)
      if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local dx = input.Position.X - dragStart.X
        local dy = input.Position.Y - dragStart.Y
        f.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dx, startPos.Y.Scale, startPos.Y.Offset + dy)
      end
    end)
  end

  local status = Instance.new("TextLabel")
  status.BackgroundTransparency = 1
  status.TextColor3 = COL_DIM
  status.Font = Enum.Font.Gotham
  status.TextSize = 12
  status.Text = "FLY: OFF  [F]"
  status.Position = UDim2.new(0, 10, 0, 28)
  status.Size = UDim2.new(0, 216, 0, 18)
  status.TextXAlignment = Enum.TextXAlignment.Left
  status.Parent = f
  S.status = status

  local fly = mkBtn(f, "FLY: OFF  [F]", 8, 52, 220, 34, 15)
  fly.MouseButton1Click:Connect(function() setFly(not S.on) end)
  S.flyBtn = fly

  local auto = mkBtn(f, "AUTO BALL: ON", 8, 92, 108, 30, 11)
  auto.MouseButton1Click:Connect(function()
    S.auto = not S.auto
    saveCfg()
    if refreshUi then refreshUi() end
  end)
  S.autoBtn = auto

  local look = mkBtn(f, "LOOK: OFF", 128, 92, 100, 30, 11)
  look.MouseButton1Click:Connect(function()
    S.look = not S.look
    saveCfg()
    if refreshUi then refreshUi() end
  end)
  S.lookBtn = look

  local spdMinus = mkBtn(f, "SPEED -", 8, 128, 68, 30, 11)
  spdMinus.MouseButton1Click:Connect(function()
    S.speed = math.clamp(S.speed - 10, 10, 400)
    saveCfg()
    if refreshUi then refreshUi() end
  end)
  local spdLabel = Instance.new("TextLabel")
  spdLabel.BackgroundTransparency = 1
  spdLabel.TextColor3 = COL_TXT
  spdLabel.Font = Enum.Font.GothamBold
  spdLabel.TextSize = 12
  spdLabel.Text = "SPD 70"
  spdLabel.Position = UDim2.new(0, 78, 0, 128)
  spdLabel.Size = UDim2.new(0, 68, 0, 30)
  spdLabel.Parent = f
  S.spdLabel = spdLabel
  local spdPlus = mkBtn(f, "SPEED +", 148, 128, 80, 30, 11)
  spdPlus.MouseButton1Click:Connect(function()
    S.speed = math.clamp(S.speed + 10, 10, 400)
    saveCfg()
    if refreshUi then refreshUi() end
  end)

  local smMinus = mkBtn(f, "SMOOTH -", 8, 164, 108, 30, 11)
  smMinus.MouseButton1Click:Connect(function()
    S.smooth = math.clamp(S.smooth - 2, 2, 40)
    saveCfg()
    if refreshUi then refreshUi() end
  end)
  local smLabel = Instance.new("TextLabel")
  smLabel.BackgroundTransparency = 1
  smLabel.TextColor3 = COL_TXT
  smLabel.Font = Enum.Font.GothamBold
  smLabel.TextSize = 12
  smLabel.Text = "SM 12"
  smLabel.Position = UDim2.new(0, 128, 0, 164)
  smLabel.Size = UDim2.new(0, 44, 0, 30)
  smLabel.Parent = f
  S.smLabel = smLabel
  local smPlus = mkBtn(f, "SMOOTH +", 172, 164, 56, 30, 10)
  smPlus.MouseButton1Click:Connect(function()
    S.smooth = math.clamp(S.smooth + 2, 2, 40)
    saveCfg()
    if refreshUi then refreshUi() end
  end)

  local up = mkBtn(f, "UP  (hold)", 8, 200, 108, 34, 12)
  up.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
      S.holdUp = true
      S.manualUntil = os.clock() + 0.7
    end
  end)
  up.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then S.holdUp = false end
  end)
  local down = mkBtn(f, "DOWN  (hold)", 128, 200, 100, 34, 12)
  down.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
      S.holdDown = true
      S.manualUntil = os.clock() + 0.7
    end
  end)
  down.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then S.holdDown = false end
  end)

  local modeBtn = mkBtn(f, "MODE: AUTO", 8, 240, 220, 30, 12)
  modeBtn.MouseButton1Click:Connect(function() cycleMode() end)
  S.modeBtn = modeBtn

  local scanBtn = mkBtn(f, "SCAN", 8, 276, 108, 30, 12)
  scanBtn.MouseButton1Click:Connect(function() pcall(doScan) end)
  local unload = mkBtn(f, "UNLOAD [H]", 124, 276, 104, 30, 12)
  unload.MouseButton1Click:Connect(function() pcall(stopAll) end)

  local sendBtn = mkBtn(f, "SEND MOVE: ON", 8, 312, 108, 30, 12)
  sendBtn.MouseButton1Click:Connect(function()
    S.send = not S.send
    if refreshUi then refreshUi() end
  end)
  S.sendBtn = sendBtn

  local suspBtn = mkBtn(f, "SUSP: ON", 124, 312, 104, 30, 11)
  suspBtn.MouseButton1Click:Connect(function()
    S.gentle = not S.gentle
    if S.on then
      local r2, h2 = getRig()
      if r2 then initRig(r2, h2) end
    end
    if refreshUi then refreshUi() end
  end)
  S.suspBtn = suspBtn

  local netMinus = mkBtn(f, "NET -", 8, 384, 66, 30, 12)
  netMinus.MouseButton1Click:Connect(function()
    S.netMax = math.max(8, (S.netMax or 20) - 8); S.adaptCut = 0
    S.netLast = os.clock()
    if refreshUi then refreshUi() end
  end)
  local netPlus = mkBtn(f, "NET +", 80, 384, 66, 30, 12)
  netPlus.MouseButton1Click:Connect(function()
    S.netMax = math.min(140, (S.netMax or 20) + 8); S.adaptCut = 0
    S.netLast = os.clock()
    if refreshUi then refreshUi() end
  end)
  local netLabel = Instance.new("TextLabel")
  netLabel.BackgroundTransparency = 1
  netLabel.TextColor3 = COL_DIM
  netLabel.Font = Enum.Font.GothamBold
  netLabel.TextSize = 11
  netLabel.Text = "stream 45/s"
  netLabel.Position = UDim2.new(0, 152, 0, 384)
  netLabel.Size = UDim2.new(0, 78, 0, 30)
  netLabel.Parent = f
  S.netLabel = netLabel

  local pktBtn = mkBtn(f, "PKT: AIR  (up allowed)", 8, 418, 220, 30, 10)
  pktBtn.MouseButton1Click:Connect(function()
    local order = { "AIR", "POS", "VERT", "AUTO", "FULL", "OFF" }
    local at = 1
    for i, m in ipairs(order) do if m == S.pktMode then at = i end end
    S.pktMode = order[(at % #order) + 1]
    saveCfg()
    if refreshUi then refreshUi() end
    if S.status then
      if S.pktMode == "AIR" then S.status.Text = "PKT AIR: pos + vy + airborne state (v27)"
      elseif S.pktMode == "VERT" then S.status.Text = "PKT VERT: x/y/z + vertical speed byte only"
      elseif S.pktMode == "AUTO" then S.status.Text = "PKT AUTO: POS on the ground, air bytes only while airborne"
      elseif S.pktMode == "FULL" then S.status.Text = "PKT FULL: pos + move dir + vy + air state"
      elseif S.pktMode == "POS" then S.status.Text = "PKT POS: x/y/z only (v15 packet, state bytes untouched)"
      else S.status.Text = "PKT OFF: the game's own packet, nothing patched" end
    end
  end)
  S.airBtn = pktBtn

  local physBtn = mkBtn(f, "PHYS: OFF  (anchored, no pull-back)", 8, 452, 220, 30, 10)
  physBtn.MouseButton1Click:Connect(function()
    S.phys = not S.phys
    saveCfg()
    if S.on then
      local r2, h2 = getRig()
      if r2 then initRig(r2, h2) end
    end
    if refreshUi then refreshUi() end
  end)
  S.physBtn = physBtn

  local recBtn = mkBtn(f, "REC 5s (walk, FLY off)", 8, 348, 150, 30, 11)
  recBtn.MouseButton1Click:Connect(function()
    if S.rec.on then pcall(finishRec) else pcall(startRec) end
  end)
  S.recBtn = recBtn
  local decBtn = mkBtn(f, "CLEAR DEC", 164, 348, 64, 30, 10)
  decBtn.MouseButton1Click:Connect(function()
    S.dec = nil
    S.bufOffs = nil
    S.recMsg = nil
    if S.status then S.status.Text = "decoder cleared" end
  end)

  local diag = Instance.new("TextLabel")
  diag.BackgroundTransparency = 1
  diag.TextColor3 = COL_DIM
  diag.Font = Enum.Font.Gotham
  diag.TextSize = 10
  diag.Text = "off - press F or FLY"
  diag.Position = UDim2.new(0, 8, 0, 486)
  diag.Size = UDim2.new(0, 222, 0, 44)
  diag.TextWrapped = true
  diag.TextXAlignment = Enum.TextXAlignment.Left
  diag.Parent = f
  S.diag = diag

  refreshUi = function()
    if S.recBtn then
      S.recBtn.BackgroundColor3 = S.rec.on and COL_WARN or COL_OFF
    end
    if S.flyBtn then
      S.flyBtn.Text = S.on and "FLY: ON  [F]" or "FLY: OFF  [F]"
      S.flyBtn.BackgroundColor3 = S.on and COL_ON or COL_OFF
    end
    if S.autoBtn then
      S.autoBtn.Text = S.auto and "AUTO BALL: ON" or "AUTO BALL: OFF"
      S.autoBtn.BackgroundColor3 = S.auto and COL_ON or COL_OFF
    end
    if S.lookBtn then
      S.lookBtn.Text = S.look and "LOOK: ON" or "LOOK: OFF"
      S.lookBtn.BackgroundColor3 = S.look and COL_ON or COL_OFF
    end
    if S.sendBtn then
      S.sendBtn.Text = S.send and "SEND MOVE: ON" or "SEND MOVE: OFF"
      S.sendBtn.BackgroundColor3 = S.send and COL_ON or COL_OFF
    end
    if S.suspBtn then
      S.suspBtn.Text = S.gentle and "SUSP: OFF" or "SUSP: ON"
      S.suspBtn.BackgroundColor3 = S.gentle and COL_OFF or COL_ON
    end
    if S.modeBtn then
      S.modeBtn.Text = "MODE: " .. S.mode .. (S.autoSwitched and " (->CTRL)" or "")
      S.modeBtn.BackgroundColor3 = (S.mode == "CTRL3D" or S.autoSwitched) and COL_WARN or COL_OFF
    end
    if S.physBtn then
      S.physBtn.Text = S.phys and "PHYS: ON  (unanchored, can pull back)" or "PHYS: OFF  (anchored, no pull-back)"
      S.physBtn.BackgroundColor3 = S.phys and COL_ON or COL_OFF
    end
    if S.airBtn then
      if S.pktMode == "AIR" then S.airBtn.Text = "PKT: AIR  (pos + vy + air state)"
      elseif S.pktMode == "VERT" then S.airBtn.Text = "PKT: VERT  (pos + vertical speed byte)"
      elseif S.pktMode == "AUTO" then S.airBtn.Text = "PKT: AUTO  (POS grounded, air bytes in the air)"
      elseif S.pktMode == "FULL" then S.airBtn.Text = "PKT: FULL  (pos + move + air state)"
      elseif S.pktMode == "POS" then S.airBtn.Text = "PKT: POS only  (v15 packet)"
      else S.airBtn.Text = "PKT: OFF  (game packet untouched)" end
      S.airBtn.BackgroundColor3 = (S.pktMode == "AUTO" or S.pktMode == "FULL" or S.pktMode == "VERT") and COL_ON or COL_OFF
    end
    if S.netLabel then S.netLabel.Text = string.format("stream %d/s", math.floor((S.netMax or 20) + 0.5)) end
    if S.spdLabel then S.spdLabel.Text = string.format("SPD %d", math.floor(S.speed + 0.5)) end
    if S.smLabel then S.smLabel.Text = string.format("SM %d", math.floor(S.smooth + 0.5)) end
  end
  refreshUi()
  S.lastUi = 0
  pushUi(os.clock())
end

-- ===== inputs =====
local KEYMAP = {
  [Enum.KeyCode.W] = "w",
  [Enum.KeyCode.A] = "a",
  [Enum.KeyCode.S] = "s",
  [Enum.KeyCode.D] = "d",
  [Enum.KeyCode.Space] = "up",
  [Enum.KeyCode.LeftShift] = "down",
  [Enum.KeyCode.LeftControl] = "down",
}

local function onInputBegan(input, gp)
  if gp then return end
  if input.KeyCode == Enum.KeyCode.F then
    setFly(not S.on)
    return
  end
  if input.KeyCode == Enum.KeyCode.H then
    pcall(stopAll)
    return
  end
  local n = KEYMAP[input.KeyCode]
  if n then
    S.keys[n] = true
    S.manualUntil = os.clock() + 0.7
  end
end

local function onInputEnded(input)
  local n = KEYMAP[input.KeyCode]
  if n then S.keys[n] = false end
end

-- ===== boot =====
loadCfg()
local okUi, errUi = pcall(buildUi)
if not okUi then warn("[IllegalFly] UI error: " .. tostring(errUi)) end
installSniff()
-- v13: a previous run (or a stopped game controller) can leave the character's
-- controller suspended - that is what made the alt stand frozen as soon as the
-- script loaded. Free it on load, and again shortly after, while FLY is off.
pcall(freeRig)
if type(task) == "table" and task.delay then
  task.delay(1.5, function() if not S.on and not S.teach then pcall(freeRig) end end)
end

connect(UIS.InputBegan, onInputBegan)
connect(UIS.InputEnded, onInputEnded)
local bound = false
if RunService.BindToRenderStep then
  bound = pcall(function() RunService:BindToRenderStep("IllegalFlyStep", 2000, step) end)
end
if not bound then connect(RunService.RenderStepped, step) end
connect(RunService.Stepped, onStepped)
connect(RunService.Heartbeat, onHeartbeat)
connect(LP.CharacterAdded, function()
  S.keys = {}
  S.root, S.hum, S.pos, S.vel, S.rot, S.lastWrite = nil, nil, nil, nil, nil, nil
  S.teach = false
  if type(task) == "table" and task.delay then
    task.delay(0.6, function() if not S.on and not S.teach then pcall(freeRig) end end)
  end
end)

genv.IllegalFlyStop = stopAll

return "Illegal Fly v27 loaded: press F (or tap FLY) - anchored by default (no pull-back), PKT AIR writes the airborne bytes so the main can see you go up"




