"""Catalogue des animations R6 de l'Alpha (T-014, AG-05) : donnees pures, sans Blender.

Source des durees et des IDs : docs/05-Design/alpha-assets.md et docs/05-Design/fighters/*.md.
Les durees sont en frames a 60 FPS (alpha-gameplay.md §0) ; la duree en secondes = frames / 60.
La duree d'une action reste definie par la configuration du serveur : l'animation la suit (le lecteur
client ajuste la vitesse du clip, voir src/client/Animation/AnimationPlayer.luau).

Langage des poses (par cle) : chaque cle donne seulement ce qui s'ecarte de la pose neutre.
  Torse  : lean (avant +), tilt (gauche +), twist (gauche +) en degres ; fwd, up, side (gauche +) en studs
  Tete   : nod (vers le bas +), turn (gauche +), htilt (gauche +) en degres
  Membre : ra, la, rl, ll = (elevation, azimut) en degres. Elevation 0 = pendant, 90 = horizontal, 180 = vers le haut.
           Azimut 0 = vers l'avant, +90 = vers l'exterieur du corps, -90 = vers l'interieur, 180 = vers l'arriere.
Le personnage regarde -Y dans Blender (Roblox : -Z). Son bras droit est a -X dans Blender (Roblox : +X).
Marqueurs : Impact (debut de la phase active, instant de l'effet visuel/sonore), ActiveEnd, RecoveryEnd, etc.
Un marqueur est cosmetique : l'impact reel est decide par le serveur (AG-04).
"""

from __future__ import annotations

FPS = 60

NEUTRAL: dict = {}


def K(frame: float, **pose) -> tuple[float, dict]:
    return (frame, pose)


# Poses de reference ------------------------------------------------------------------------------
def guard(**extra):
    base = dict(lean=8, ra=(75, -25), la=(75, -25), nod=6)
    base.update(extra)
    return base


def crouch_pose(depth: float, **extra):
    """Accroupi R6 (pas de genou) : le torse descend de `depth`, les jambes s'ecartent pour garder les pieds au sol."""
    import math

    spread = math.degrees(math.acos(max(0.0, (2.0 - depth) / 2.0)))
    base = dict(up=-depth, rl=(spread, 90), ll=(spread, 90), lean=10)
    base.update(extra)
    return base


ENTRIES: list[dict] = []


def add(anim_id, prio, frames, priority, keys, markers=(), loop=False, fighter=None, desc="", camera=False):
    ENTRIES.append(
        dict(
            id=anim_id,
            prio=prio,
            frames=frames,
            priority=priority,
            loop=loop,
            fighter=fighter,
            markers=[list(m) for m in markers],
            keys=keys,
            desc=desc,
            camera=camera,
        )
    )


# --- Communs --------------------------------------------------------------------------------------
add("UB_Anim_CommonHitReact_Front", "P1", 27, "Action2", [
    K(0, lean=-18, nod=-12, ra=(40, 20), la=(40, 20), fwd=0.3),
    K(5, lean=-26, nod=-18, ra=(55, 30), la=(55, 30), fwd=0.5),
    K(27, lean=-6, nod=-4, ra=(20, 10), la=(20, 10)),
], [(0, "Impact"), (27, "RecoveryEnd")], desc="Flinch de face, 27 f = HitStun 0,45 s ; dernier etat tenu")
add("UB_Anim_CommonHitReact_Back", "P1", 27, "Action2", [
    K(0, lean=20, nod=14, ra=(-35, 15), la=(-35, 15), fwd=-0.3),
    K(5, lean=30, nod=20, ra=(-50, 20), la=(-50, 20), fwd=-0.5),
    K(27, lean=8, nod=5, ra=(-15, 8), la=(-15, 8)),
], [(0, "Impact"), (27, "RecoveryEnd")], desc="Flinch de dos")
add("UB_Anim_CommonKnockback_Default", "P2", 18, "Action2", [
    K(0, lean=-25, nod=-15, ra=(60, 60), la=(60, 60), rl=(20, 0), ll=(-15, 0)),
    K(9, lean=-32, nod=-20, ra=(75, 70), la=(75, 70), rl=(25, 0), ll=(-20, 0)),
    K(18, lean=-25, nod=-15, ra=(60, 60), la=(60, 60), rl=(20, 0), ll=(-15, 0)),
], loop=True, desc="Pose en vol pendant un knockback (boucle, arretee par le gameplay)")
add("UB_Anim_CommonWakeUp_Default", "P1", 24, "Action2", [
    K(0, up=-1.6, lean=70, ra=(60, 40), la=(60, 40), rl=(100, 0), ll=(60, 0), nod=20),
    K(10, up=-1.0, lean=45, ra=(35, 30), la=(35, 30), rl=(70, 0), ll=(40, 0), nod=10),
    K(24),
], [(0, "Start"), (24, "RecoveryEnd")], desc="Releve en 0,4 s (24 f)")
add("UB_Anim_CommonGuardBreak_Default", "P1", 90, "Action2", [
    K(0, lean=-14, nod=-10, ra=(60, 50), la=(60, 50), rl=(10, 20), ll=(10, 20), up=-0.2),
    K(15, lean=-6, nod=-18, ra=(35, 40), la=(35, 40), rl=(15, 25), ll=(15, 25), up=-0.4, twist=10),
    K(45, lean=-10, nod=-22, ra=(25, 30), la=(25, 30), rl=(12, 22), ll=(12, 22), up=-0.4, twist=-10),
    K(75, lean=-6, nod=-18, ra=(35, 40), la=(35, 40), rl=(15, 25), ll=(15, 25), up=-0.4, twist=10),
    K(90, lean=-14, nod=-10, ra=(60, 50), la=(60, 50), rl=(10, 20), ll=(10, 20), up=-0.2),
], [(0, "Impact")], loop=True, desc="Garde brisee, boucle de 1,5 s")
add("UB_Anim_CommonGrabbed_Default", "P2", 30, "Action3", [
    K(0, lean=-6, nod=-10, up=0.4, ra=(120, 30), la=(120, 30), rl=(10, 10), ll=(10, 10)),
    K(15, lean=-10, nod=-14, up=0.5, ra=(130, 35), la=(130, 35), rl=(18, 14), ll=(18, 14), twist=8),
    K(30, lean=-6, nod=-10, up=0.4, ra=(120, 30), la=(120, 30), rl=(10, 10), ll=(10, 10)),
], loop=True, desc="Cible saisie : suspendue, bras leves (boucle)")
add("UB_Anim_MvpVictoryPose_Default", "P1", 300, "Action4", [
    K(0, lean=0, ra=(20, 20), la=(20, 20)),
    K(30, lean=-6, nod=-8, ra=(150, 20), la=(60, 40), up=0.1),
    K(150, lean=-6, nod=-8, ra=(160, 15), la=(60, 40), up=0.1),
    K(300, lean=-6, nod=-8, ra=(160, 15), la=(60, 40), up=0.1),
], [(30, "PoseReached"), (300, "End")], desc="Pose de victoire fixe de 5 s (A-06) : poing droit leve")


# --- Combattants ------------------------------------------------------------------------------------
def m1(fighter, hit, desc, windup, strike, finisher=False):
    add(f"UB_Anim_{fighter}M1_Hit{hit}", "P1", 21, "Action", [
        K(0, **windup),
        K(6, **strike),
        K(12, **strike),
        K(21, **windup),
    ], [(6, "Impact"), (12, "ActiveEnd"), (21, "RecoveryEnd")], fighter=fighter, desc=desc)


RB = "RubberBrawler"
VS = "VoidSorcerer"
m1(RB, 1, "Jab gauche", guard(), guard(twist=-18, lean=14, la=(95, 0), ra=(80, -35), fwd=-0.3))
m1(RB, 2, "Direct droit", guard(), guard(twist=22, lean=14, ra=(95, 0), la=(80, -35), fwd=-0.3))
m1(RB, 3, "Crochet gauche", guard(), guard(twist=-30, lean=10, la=(90, -50), ra=(80, -30), fwd=-0.2))
m1(RB, 4, "Finisher : poing droit qui s'allonge de 2 studs puis revient (etirement visuel : T-009)",
   guard(), guard(twist=30, lean=22, ra=(98, 0), la=(70, -40), fwd=-0.6, nod=0))
m1(VS, 1, "Paume droite", dict(lean=4, ra=(40, 0), la=(40, -20)), dict(twist=18, lean=8, ra=(95, 0), la=(50, -25), fwd=-0.2))
m1(VS, 2, "Revers gauche", dict(lean=4, ra=(40, 0), la=(40, -20)), dict(twist=-20, lean=6, la=(90, 70), ra=(50, -30)))
m1(VS, 3, "Double paume", dict(lean=2, ra=(50, 0), la=(50, 0)), dict(lean=14, ra=(95, -10), la=(95, -10), fwd=-0.3))
m1(VS, 4, "Finisher : poussee a deux mains", dict(lean=-2, ra=(60, -10), la=(60, -10)),
   dict(lean=20, ra=(100, -5), la=(100, -5), fwd=-0.6, up=-0.1))

for fighter, color in ((RB, "bras comprime"), (VS, "paume ramenee")):
    if fighter == RB:
        keys = [
            K(0, lean=8, ra=(70, -30), la=(70, -30)),
            K(14, lean=-8, twist=-25, ra=(-40, 0), la=(70, -30), fwd=0.5, up=-0.2),
            K(27, lean=-12, twist=-30, ra=(-55, 0), la=(70, -30), fwd=0.6, up=-0.3),
            K(36, lean=24, twist=30, ra=(100, 0), la=(60, -40), fwd=-0.9),
            K(60, lean=8, ra=(70, -30), la=(70, -30)),
        ]
        desc = "Coup de Belier : poing ramene en arriere, bras comprime (0-27 f), detente (27-36 f), recuperation (36-60 f)"
    else:
        keys = [
            K(0, lean=4, ra=(40, 0), la=(40, -20)),
            K(27, lean=-6, twist=20, ra=(30, 60), la=(40, -20), up=-0.1),
            K(36, lean=16, twist=-20, ra=(100, 0), la=(40, -30), fwd=-0.6),
            K(60, lean=4, ra=(40, 0), la=(40, -20)),
        ]
        desc = "Paume Gravitique : paume ramenee a la hanche (0-27 f), poussee (27-36 f), recuperation (36-60 f)"
    add(f"UB_Anim_{fighter}Heavy_Strike", "P1", 60, "Action", keys,
        [(27, "Impact"), (36, "ActiveEnd"), (60, "RecoveryEnd")], fighter=fighter, desc=desc)

add(f"UB_Anim_{RB}Guard_Idle", "P1", 60, "Action", [
    K(0, **guard(lean=14, nod=10, ra=(100, -35), la=(100, -35))),
    K(30, **guard(lean=18, nod=12, ra=(105, -38), la=(105, -38), up=-0.1)),
    K(60, **guard(lean=14, nod=10, ra=(100, -35), la=(100, -35))),
], loop=True, fighter=RB, desc="Garde : avant-bras croises devant le visage, buste legerement comprime")
add(f"UB_Anim_{VS}Guard_Idle", "P1", 60, "Action", [
    K(0, lean=-2, ra=(95, 10), la=(30, -10)),
    K(30, lean=-2, ra=(100, 8), la=(30, -10), up=0.05),
    K(60, lean=-2, ra=(95, 10), la=(30, -10)),
], loop=True, fighter=VS, desc="Garde : main ouverte levee, paume vers l'avant")

# Dashes
add(f"UB_Anim_{RB}Dash_Offensive", "P2", 21, "Movement", [
    K(0, lean=6, ra=(40, 0)),
    K(6, lean=-4, twist=-20, ra=(100, 0), la=(-60, 0), fwd=0.4),
    K(21, lean=30, ra=(100, 0), la=(-40, 0), rl=(-35, 0), ll=(30, 0), fwd=-0.5),
], [(6, "Launch"), (21, "RecoveryEnd")], fighter=RB, desc="Bras tendu (0-6 f), le corps suit en fronde (6-21 f)")
add(f"UB_Anim_{RB}Dash_Defensive", "P2", 18, "Movement", [
    K(0, up=-0.7, lean=20, ra=(50, -30), la=(50, -30), rl=(40, 90), ll=(40, 90)),
    K(4, up=-0.9, lean=26, ra=(60, -30), la=(60, -30), rl=(50, 90), ll=(50, 90)),
    K(18, lean=-18, ra=(60, 40), la=(60, 40), rl=(20, 0), ll=(-20, 0)),
], [(4, "Launch"), (18, "RecoveryEnd")], fighter=RB, desc="Corps compresse (0-4 f) puis bond arriere")
add(f"UB_Anim_{RB}Dash_Lateral", "P2", 15, "Movement", [
    K(0, up=-0.6, tilt=-6, ra=(50, 40), la=(50, 40)),
    K(5, up=0.3, tilt=-18, ra=(70, 70), la=(70, 70), rl=(15, 90), ll=(-10, 90), fwd=0),
    K(15, tilt=-4, ra=(30, 30), la=(30, 30)),
], [(5, "Launch"), (15, "RecoveryEnd")], fighter=RB, desc="Rebond sur le cote, ecrasement puis etirement")
add(f"UB_Anim_{VS}Dash_Offensive", "P2", 21, "Movement", [
    K(0, lean=4, ra=(40, 0), la=(40, -20)),
    K(6, lean=-2, ra=(60, -30), la=(60, -30), up=-0.2, nod=-4),
    K(21, lean=24, ra=(30, 20), la=(30, -20), rl=(-25, 0), ll=(20, 0)),
], [(6, "Vanish"), (21, "RecoveryEnd")], fighter=VS, desc="Pose de disparition (6 f), glissade (9 f), reste de la glissade")
add(f"UB_Anim_{VS}Dash_Defensive", "P2", 18, "Movement", [
    K(0, lean=4, ra=(40, 0), la=(40, -20)),
    K(5, lean=-10, ra=(70, 40), la=(70, 40), up=-0.2),
    K(18, lean=-20, ra=(40, 30), la=(40, 30), rl=(20, 0), ll=(-20, 0)),
], [(5, "Vanish"), (18, "RecoveryEnd")], fighter=VS, desc="Repli : pose de disparition puis glissade arriere")
add(f"UB_Anim_{VS}Dash_Lateral", "P2", 13, "Movement", [
    K(0, tilt=0, ra=(40, 0), la=(40, -20)),
    K(5, tilt=-16, ra=(70, 80), la=(70, 80), rl=(15, 90), ll=(-5, 90)),
    K(13, tilt=-4, ra=(35, 30), la=(35, 30)),
], [(5, "Vanish"), (13, "RecoveryEnd")], fighter=VS, desc="Glissade laterale (13 f = 0,2125 s)")

# Capacites Rubber Brawler
add(f"UB_Anim_{RB}SlingFist_Cast", "P1", 48, "Action", [
    K(0, **guard()),
    K(21, lean=-14, twist=-35, ra=(-60, 0), la=(70, -30), fwd=0.5, up=-0.2),
    K(36, lean=30, twist=35, ra=(100, 0), la=(60, -40), fwd=-1.0),
    K(48, **guard()),
], [(21, "Impact"), (36, "ActiveEnd"), (48, "RecoveryEnd")], fighter=RB,
    desc="Arme 21 f, extension tenue 15 f, retour 12 f (le bras etire est un mesh : T-009/T-015)")
add(f"UB_Anim_{RB}SpringBarrage_Start", "P1", 21, "Action", [
    K(0, **guard()),
    K(21, lean=18, ra=(85, -10), la=(60, -20), twist=-8, up=-0.2),
], [(21, "LoopStart")], fighter=RB, desc="Mise en garde de la rafale (0,35 s)")
add(f"UB_Anim_{RB}SpringBarrage_Loop", "P1", 9, "Action", [
    K(0, lean=18, ra=(100, -5), la=(55, -25), twist=-10, up=-0.2),
    K(4, lean=18, ra=(55, -25), la=(100, -5), twist=10, up=-0.2),
    K(9, lean=18, ra=(100, -5), la=(55, -25), twist=-10, up=-0.2),
], [(0, "Hit"), (4, "Hit")], loop=True, fighter=RB, desc="Boucle de 9 f, poings alternes (un coup toutes les 0,15 s)")
add(f"UB_Anim_{RB}SpringBarrage_End", "P1", 9, "Action", [
    K(0, lean=18, ra=(100, -5), la=(55, -25), twist=-10, up=-0.2),
    K(9, **guard()),
], [(9, "RecoveryEnd")], fighter=RB, desc="Recuperation de la rafale (9 f)")
add(f"UB_Anim_{RB}ElasticGrapple_Cast", "P1", 24, "Action", [
    K(0, **guard()),
    K(24, lean=-6, ra=(105, 25), la=(105, 25), fwd=0.2),
], [(24, "Impact")], fighter=RB, desc="Les deux bras se tendent (24 f)")
add(f"UB_Anim_{RB}ElasticGrapple_Pull", "P1", 15, "Action", [
    K(0, lean=-6, ra=(105, 25), la=(105, 25), fwd=0.2),
    K(15, lean=10, ra=(60, -10), la=(60, -10), fwd=-0.4),
], [(15, "PullEnd")], fighter=RB, desc="Traction (15 f = 0,25 s)")
add(f"UB_Anim_{RB}ElasticGrapple_Headbutt", "P1", 12, "Action", [
    K(0, lean=-10, nod=-20, ra=(60, -10), la=(60, -10)),
    K(6, lean=35, nod=25, ra=(40, 20), la=(40, 20), fwd=-0.8),
    K(12, lean=8, nod=6, ra=(40, 20), la=(40, 20)),
], [(6, "Impact"), (12, "RecoveryEnd")], fighter=RB, desc="Coup de tete (12 f, impact a 0,1 s)")
add(f"UB_Anim_{RB}MeteorSpring_Crouch", "P1", 30, "Action", [
    K(0, **guard()),
    K(30, **crouch_pose(1.1, ra=(40, 60), la=(40, 60), lean=25)),
], [(30, "Launch")], fighter=RB, desc="Accroupi, corps comprime (0,5 s)")
add(f"UB_Anim_{RB}MeteorSpring_Air", "P1", 30, "Action", [
    K(0, up=0.2, lean=-10, ra=(160, 10), la=(160, 10), rl=(25, 0), ll=(15, 0)),
    K(15, up=0.4, lean=0, ra=(150, 15), la=(150, 15), rl=(20, 0), ll=(10, 0)),
    K(30, up=0.2, lean=28, ra=(60, 40), la=(60, 40), rl=(15, 0), ll=(15, 0)),
], [(30, "Land")], fighter=RB, desc="Phase aerienne ; le saut est scripte (la pose suit l'arc)")
add(f"UB_Anim_{RB}MeteorSpring_Land", "P1", 18, "Action", [
    K(0, **crouch_pose(1.3, ra=(60, 70), la=(60, 70), lean=30)),
    K(6, **crouch_pose(1.3, ra=(60, 70), la=(60, 70), lean=30)),
    K(18, **guard()),
], [(0, "Impact"), (18, "RecoveryEnd")], fighter=RB, desc="Reception, impact a la frame 0 de la phase (0,3 s de recuperation)")
add(f"UB_Anim_{RB}ColossusFist_Cast", "P1", 42, "Action", [
    K(0, **guard()),
    K(28, lean=-12, twist=-30, ra=(-70, 0), la=(70, -30), fwd=0.5, up=-0.2),
    K(42, lean=10, twist=-35, ra=(-80, 0), la=(70, -30), fwd=0.6, up=-0.3),
], [(42, "Impact")], fighter=RB, desc="Activation 0,7 s (42 f, decision proprietaire du 20/12/2026, CdCF v0.2) : le bras droit se charge (poing geant = mesh, T-015)")
add(f"UB_Anim_{RB}ColossusFist_Whiff", "P2", 60, "Action", [
    K(0, lean=10, twist=-35, ra=(-80, 0), la=(70, -30), fwd=0.6, up=-0.3),
    K(6, lean=40, twist=35, ra=(100, 0), la=(60, -40), fwd=-1.2),
    K(36, lean=36, twist=30, ra=(95, 0), la=(60, -40), fwd=-1.0, up=-0.2),
    K(60, **guard()),
], [(6, "Impact"), (60, "RecoveryEnd")], fighter=RB, desc="Ultime manque, recuperation de 1,0 s")
add(f"UB_Anim_{RB}ColossusFist_Caster", "P1", 150, "Action3", [
    K(0, lean=10, twist=-35, ra=(-80, 0), la=(70, -30), fwd=0.6, up=-0.3),
    K(10, lean=-10, twist=30, ra=(150, 10), la=(60, -30), fwd=-0.6, up=0.3),
    K(24, lean=0, twist=0, ra=(160, 10), la=(60, -30), up=0.1),
    K(84, lean=0, ra=(175, 10), la=(60, -30), up=0.2),
    K(114, lean=35, ra=(95, 0), la=(60, -30), fwd=-0.9, up=-0.3),
    K(150, **guard()),
], [(12, "LaunchHit"), (24, "FistForms"), (84, "Slam"), (114, "Impact"), (150, "End")], fighter=RB,
    desc="Cinematique 2,5 s : uppercut 0-24, poing se forme 24-84, ecrasement 84-114, onde 114-150")
add(f"UB_Anim_{RB}ColossusFist_Victim", "P1", 150, "Action4", [
    K(0, lean=-5),
    K(12, lean=-30, nod=-20, ra=(120, 30), la=(120, 30), up=0.4),
    K(24, lean=-15, nod=-15, ra=(130, 40), la=(130, 40), up=0.8, rl=(20, 10), ll=(10, 10)),
    K(84, lean=-10, nod=-10, ra=(140, 40), la=(140, 40), up=0.9, rl=(25, 12), ll=(15, 12), twist=10),
    K(114, lean=10, nod=15, ra=(80, 50), la=(80, 50), up=-0.8, rl=(30, 60), ll=(30, 60)),
    K(150, lean=40, nod=20, ra=(30, 20), la=(30, 20), up=-1.4, rl=(80, 0), ll=(70, 0)),
], [(12, "Launched"), (84, "Slam"), (114, "Impact"), (150, "End")], fighter=RB,
    desc="Cible : projetee, flotte, ecrasee, au sol ; deplacements verticaux scriptes en plus")
add(f"UB_Anim_{RB}ColossusFist_Camera", "P2", 150, "Core", [], [(0, "Start"), (150, "End")], fighter=RB,
    desc="Trajectoire de camera : pas une animation de rig R6, hors perimetre Blender R6 (repli : orbite lente scriptee)",
    camera=True)

# Capacites Void Sorcerer
add(f"UB_Anim_{VS}PullOrb_Cast", "P1", 36, "Action", [
    K(0, lean=4, ra=(40, 0), la=(40, -20)),
    K(21, lean=8, twist=-12, ra=(95, 0), la=(40, -20), fwd=-0.2),
    K(36, lean=4, ra=(40, 0), la=(40, -20)),
], [(21, "Impact"), (36, "RecoveryEnd")], fighter=VS, desc="Bras tendu (21 f), lancer, recuperation (0,6 s au total)")
add(f"UB_Anim_{VS}RepulseWave_Cast", "P1", 36, "Action", [
    K(0, lean=2, ra=(40, 0), la=(40, -20)),
    K(14, lean=-8, ra=(70, 40), la=(70, 40), up=-0.1),
    K(18, lean=14, ra=(100, -5), la=(100, -5), fwd=-0.5),
    K(24, lean=14, ra=(100, -5), la=(100, -5), fwd=-0.5),
    K(36, lean=2, ra=(40, 0), la=(40, -20)),
], [(18, "Impact"), (24, "ActiveEnd"), (36, "RecoveryEnd")], fighter=VS,
    desc="Paume ramenee puis poussee (activation 18 f, impact a 0,30 s)")
add(f"UB_Anim_{VS}VoidStep_Cast", "P2", 18, "Action", [
    K(0, lean=2, ra=(40, 0), la=(40, -20)),
    K(9, lean=-6, ra=(60, 30), la=(60, 30), up=-0.2),
    K(18, lean=8, ra=(70, -10), la=(50, -20)),
], [(9, "Vanish"), (18, "RecoveryEnd")], fighter=VS, desc="Disparition (9 f), reapparition et pose (9 f)")
add(f"UB_Anim_{VS}Fracture_Cast", "P1", 48, "Action", [
    K(0, lean=2, ra=(40, 0), la=(40, -20)),
    K(14, **crouch_pose(0.9, lean=30, ra=(45, 10), la=(110, 0))),
    K(24, **crouch_pose(0.9, lean=35, ra=(30, 0), la=(110, 0))),
    K(48, lean=2, ra=(40, 0), la=(40, -20)),
], [(24, "Impact"), (48, "RecoveryEnd")], fighter=VS,
    desc="Main posee au sol (activation 24 f), le lanceur est libre a 0,8 s (48 f)")
add(f"UB_Anim_{VS}Implosion_Cast", "P1", 48, "Action", [
    K(0, lean=2, ra=(40, 0), la=(40, -20)),
    K(24, lean=-6, ra=(150, 25), la=(150, 25), up=0.2),
    K(48, lean=-6, ra=(160, 20), la=(160, 20), up=0.3, nod=-8),
], [(48, "Impact")], fighter=VS, desc="Activation 0,8 s : bras leves, la sphere se forme (VFX T-015)")
add(f"UB_Anim_{VS}Implosion_Whiff", "P2", 60, "Action", [
    K(0, lean=-6, ra=(160, 20), la=(160, 20), up=0.3, nod=-8),
    K(10, lean=20, ra=(60, 10), la=(60, 10), up=-0.2),
    K(60, lean=2, ra=(40, 0), la=(40, -20)),
], [(10, "Impact"), (60, "RecoveryEnd")], fighter=VS, desc="Ultime manque, recuperation de 1,0 s")
add(f"UB_Anim_{VS}Implosion_Caster", "P1", 150, "Action3", [
    K(0, lean=-6, ra=(160, 20), la=(160, 20), up=0.3, nod=-8),
    K(30, lean=-4, ra=(120, 40), la=(120, 40), up=0.1),
    K(108, lean=10, ra=(100, 15), la=(100, 15), fwd=-0.3, up=-0.2),
    K(132, lean=-14, ra=(165, 30), la=(165, 30), up=0.3, nod=-10),
    K(150, lean=2, ra=(40, 0), la=(40, -20)),
], [(0, "Start"), (30, "Fold"), (108, "Release"), (150, "End")], fighter=VS,
    desc="Cinematique 2,5 s : grille repliee 0-30, compression 30-108, liberation 108-132, retour 132-150")
add(f"UB_Anim_{VS}Implosion_Victim", "P1", 150, "Action4", [
    K(0, lean=-4, up=0.2),
    K(30, lean=-8, up=0.6, ra=(110, 40), la=(110, 40)),
    K(108, lean=-12, up=0.7, ra=(70, 80), la=(70, 80), twist=6, rl=(8, 0), ll=(8, 0)),
    K(132, lean=-30, up=0.9, ra=(160, 50), la=(160, 50), nod=-20),
    K(150, lean=-6, up=-0.1, ra=(40, 20), la=(40, 20)),
], [(30, "Fold"), (108, "Release"), (150, "End")], fighter=VS, desc="Cible suspendue puis liberee, posee au sol")
add(f"UB_Anim_{VS}Implosion_Camera", "P2", 150, "Core", [], [(0, "Start"), (150, "End")], fighter=VS,
    desc="Trajectoire de camera : hors perimetre Blender R6 (repli : orbite scriptee)", camera=True)

for fighter in (RB, VS):
    add(f"UB_Anim_{fighter}Spawn_Default", "P2", 90, "Action4", [
        K(0, up=-0.5, lean=30, nod=20, ra=(30, 40), la=(30, 40)) if fighter == RB else K(0, lean=-6, ra=(30, 40), la=(30, 40)),
        K(30, up=0.4, lean=-6, ra=(110, 40), la=(110, 40)) if fighter == RB else K(30, lean=4, ra=(40, 10), la=(40, 10)),
        K(60, up=-0.3, lean=12, ra=(50, 20), la=(50, 20)) if fighter == RB else K(60, lean=4, ra=(40, 0), la=(40, -20)),
        K(90, **(guard() if fighter == RB else dict(lean=2, ra=(40, 0), la=(40, -20)))),
    ], [(90, "End")], fighter=fighter,
        desc="Apparition 1,5 s : tombe et rebondit comme une balle" if fighter == RB else "Apparition 1,5 s : sort de la fissure en marchant")
    add(f"UB_Anim_{fighter}Death_Default", "P2", 90, "Action4", [
        K(0, lean=-6, nod=-8, ra=(30, 30), la=(30, 30)),
        K(30, lean=-30, nod=-20, up=-0.4, ra=(60, 60), la=(60, 60), rl=(20, 15), ll=(10, 15)),
        K(60, lean=-8, up=-1.2, ra=(20, 70), la=(20, 70), rl=(70, 40), ll=(60, 40)),
        K(90, lean=-4, up=-1.5, ra=(10, 80), la=(10, 80), rl=(85, 20), ll=(80, 20)),
    ], [(90, "End")], fighter=fighter, desc="Mort 1,5 s : s'effondre (fondu et VFX : T-015)")

# Le nom UB_Anim_<Fighter>... doit correspondre a alpha-assets.md
ENTRIES_BY_ID = {e["id"]: e for e in ENTRIES}

if __name__ == "__main__":
    import json
    import sys

    prios = {"P1": 0, "P2": 0}
    for e in ENTRIES:
        prios[e["prio"]] += 1
    print(len(ENTRIES), prios)
    if len(sys.argv) > 1:
        print(json.dumps(ENTRIES_BY_ID[sys.argv[1]], indent=1))
