#!/usr/bin/python3 -I
# render-pairs.py OUTDIR [NAME...]: real stereo pairs made from two cameras with POV-Ray, for the set that must stay pairs
# (row 1311). Parallel axes, the right camera moved along the camera's right vector by the baseline; the zero-parallax
# plane is set by cropping, never by turning the cameras (skill stereo-two-cameras). Each pair is written unmarked, side by
# side, left eye first, as PNG (or JPEG where the case says so), with a line per file: the kind, the eye size, the
# baseline, the convergence distance and the predicted disparities of the nearest and farthest surface in pixels.
# Runs in a container with POV-Ray 3.7.0.10 and povray-includes from Debian testing, Pillow and numpy.
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageFilter

out = sys.argv[1]
only = set(sys.argv[2:])
os.makedirs(out, exist_ok=True)
work = os.path.join(out, '.pov')
os.makedirs(work, exist_ok=True)

COMMON = '''
#version 3.7;
global_settings { assumed_gamma 1.0 max_trace_level 8 }
#include "colors.inc"
#include "textures.inc"
#include "stones.inc"
#include "woods.inc"
'''

SCENES = {}


def scene(name, kind, eye, base, conv, near, far, body, cam_y=1.6, cam_z=0.0, f=1.4, post=None, jpeg=None):
    SCENES[name] = dict(kind=kind, eye=eye, base=base, conv=conv, near=near, far=far, body=body, cam_y=cam_y, cam_z=cam_z,
                        f=f, post=post or [], jpeg=jpeg)


# 1. little depth: a stone relief far away, a small baseline
scene('low-depth-stone-relief', 'little depth (a relief 40 m away, 6 cm baseline)', (1600, 900), 0.06, 40, 39.5, 41, '''
light_source { <-20, 30, -10> color White }
sky_sphere { pigment { color rgb <0.6,0.7,0.9> } }
plane { z, 40 texture { T_Stone8 scale 2 } normal { granite 0.6 scale 0.8 } }
''', cam_y=0, f=1.0)
# 2. flat walls: a plastered room corner with a door
scene('flat-walls-plaster-room', 'flat walls with little texture (a plastered room)', (1440, 1080), 0.065, 4, 2.5, 6, '''
light_source { <0, 2.6, 1> color White*0.9 area_light <1,0,0>, <0,0,1>, 3, 3 }
light_source { <-1, 2, -1> color White*0.3 shadowless }
plane { z, 5 pigment { color rgb <0.92,0.9,0.85> } normal { bumps 0.05 scale 0.02 } }
plane { x, -2 pigment { color rgb <0.85,0.88,0.9> } normal { bumps 0.05 scale 0.02 } }
plane { y, 0 pigment { color rgb <0.55,0.45,0.35> } }
plane { y, 3 pigment { color White } }
box { <0.4,0,4.95>, <1.3,2.1,5.05> pigment { color rgb <0.5,0.35,0.2> } }
sphere { <1.15,1.05,4.9>, 0.04 pigment { color Gold } finish { metallic reflection 0.3 } }
box { <-1.98,1.2,2.8>, <-1.9,1.9,3.6> pigment { color rgb <0.3,0.4,0.6> } }
''', cam_y=1.5, f=1.0)
# 3. repeating tiles: a bathroom, square tiles on floor and wall
scene('repeating-tiles-bathroom', 'repeating tiles on floor and wall', (1600, 1000), 0.065, 3, 1.2, 5, '''
light_source { <0.5, 2.5, 0.5> color White }
light_source { <-1, 2, -2> color White*0.4 shadowless }
#declare Tiles = texture { pigment { checker color rgb <0.9,0.9,0.92> color rgb <0.82,0.85,0.9> scale 0.2 } finish { phong 0.6 reflection 0.05 } }
#declare Grout = texture { pigment { gradient x color_map { [0 color rgb 0.3][0.04 color rgb 0.3][0.05 color rgb 0.9][1 color rgb 0.9] } scale 0.2 } }
plane { z, 4 texture { Tiles } texture { pigment { gradient y color_map { [0 color rgbt <0.3,0.3,0.3,0>][0.05 color rgbt <0.3,0.3,0.3,0>][0.06 color rgbt 1][1 color rgbt 1] } scale 0.2 } } }
plane { y, 0 texture { Tiles } }
plane { x, -1.5 texture { Tiles rotate y*90 } }
cylinder { <0.6,0,2.5>, <0.6,0.8,2.5>, 0.25 pigment { White } finish { phong 0.8 } }
torus { 0.2, 0.05 translate <0.6,0.85,2.5> pigment { White } finish { phong 0.8 } }
box { <-0.6,0.9,3.9>, <0.4,1.6,3.98> pigment { color rgb 0.95 } finish { reflection 0.6 } }
''', cam_y=1.3, f=0.9)
# 4. a night scene: dark street, lit windows, two lamps
scene('night-street-lamps', 'a night scene (dark, a few lights)', (1920, 1080), 0.065, 12, 4, 60, '''
light_source { <-3, 4, 10> color rgb <1,0.8,0.5>*0.8 fade_distance 4 fade_power 2 }
light_source { <4, 4, 22> color rgb <1,0.8,0.5>*0.8 fade_distance 4 fade_power 2 }
sky_sphere { pigment { color rgb <0.01,0.01,0.03> } }
plane { y, 0 pigment { color rgb 0.08 } normal { granite 0.3 scale 0.3 } }
#for (I, 0, 7)
  box { <-6, 0, 6+I*6>, <-4.5, 8+mod(I*3,5), 11+I*6> pigment { color rgb 0.12 } }
  box { <-4.49, 3, 7+I*6>, <-4.48, 4, 8+I*6> pigment { color rgb <1,0.85,0.5> } finish { emission 0.9 } }
  box { <4.5, 0, 6+I*6>, <6, 7+mod(I*2,6), 11+I*6> pigment { color rgb 0.1 } }
  box { <4.48, 2, 9+I*6>, <4.49, 3.2, 10+I*6> pigment { color rgb <0.6,0.8,1> } finish { emission 0.8 } }
#end
cylinder { <-3,0,10>, <-3,4,10>, 0.08 pigment { color rgb 0.2 } }
sphere { <-3,4,10>, 0.25 pigment { color rgb <1,0.9,0.6> } finish { emission 1 } }
cylinder { <4,0,22>, <4,4,22>, 0.08 pigment { color rgb 0.2 } }
sphere { <4,4,22>, 0.25 pigment { color rgb <1,0.9,0.6> } finish { emission 1 } }
box { <-1.5,0,8>, <0.5,1.4,12> pigment { color rgb <0.3,0.05,0.05> } finish { phong 0.9 reflection 0.2 } }
''', cam_y=1.7, f=1.2, post=['noise:6'])
# 5. fog over a field of trees
scene('fog-field-trees', 'fog (a field of trees fading into it)', (1600, 900), 0.065, 15, 5, 80, '''
light_source { <30, 60, -20> color White }
sky_sphere { pigment { color rgb <0.8,0.82,0.85> } }
fog { distance 25 color rgb <0.82,0.84,0.86> }
plane { y, 0 pigment { color rgb <0.3,0.4,0.2> } normal { bumps 0.4 scale 0.5 } }
#declare R = seed(7);
#for (I, 0, 60)
  #declare X = -30 + 60*rand(R); #declare Z = 5 + 70*rand(R);
  cone { <X,0,Z>, 0.9, <X,4+2*rand(R),Z>, 0 pigment { color rgb <0.1,0.3,0.1> } normal { bumps 0.6 scale 0.2 } }
  cylinder { <X,0,Z>, <X,0.8,Z>, 0.12 pigment { color rgb <0.3,0.2,0.1> } }
#end
''', cam_y=1.6, f=1.1)
# 6. a window whose reflection differs per eye
scene('window-reflection-differs', 'a window with a reflection that differs per eye', (1600, 1000), 0.065, 3, 1.5, 30, '''
light_source { <-5, 8, -8> color White }
light_source { <2, 3, 6> color White*0.4 }
sky_sphere { pigment { gradient y color_map { [0 color rgb <0.7,0.8,1>][1 color rgb <0.2,0.3,0.7>] } } }
plane { y, 0 pigment { checker color rgb 0.6 color rgb 0.45 scale 0.5 } }
box { <-2,0,3>, <2,0.6,3.1> pigment { color rgb <0.7,0.6,0.5> } }
box { <-2,2.6,3>, <2,3.2,3.1> pigment { color rgb <0.7,0.6,0.5> } }
box { <-2,0.6,3>, <-1.6,2.6,3.1> pigment { color rgb <0.7,0.6,0.5> } }
box { <1.6,0.6,3>, <2,2.6,3.1> pigment { color rgb <0.7,0.6,0.5> } }
box { <-1.6,0.6,3.04>, <1.6,2.6,3.05> pigment { color rgbf <0.9,0.95,1,0.85> } finish { reflection { 0.15, 0.6 fresnel on } } interior { ior 1.5 } }
sphere { <0.4,1.2,7>, 0.8 pigment { color Red } finish { phong 0.8 } }
box { <-3,0,10>, <-1,2.5,11> pigment { color rgb <0.3,0.5,0.8> } }
sphere { <0,1.5,-6>, 1.4 pigment { color Yellow } }
box { <-4,0,-5>, <-2,3,-4> pigment { color Green } }
''', cam_y=1.5, f=1.0)
# 7 and 8. a vertical misalignment of a few pixels (the right eye moved down)
ROOM = '''
light_source { <2, 5, -3> color White }
light_source { <-3, 3, -2> color White*0.4 shadowless }
plane { y, 0 texture { T_Wood10 scale 0.5 } }
plane { z, 6 pigment { color rgb <0.8,0.78,0.7> } normal { bumps 0.1 scale 0.05 } }
box { <-0.8,0,2>, <0.8,0.75,2.9> texture { T_Wood3 } }
sphere { <-0.3,0.95,2.3>, 0.2 pigment { color Red } finish { phong 0.9 } }
cylinder { <0.35,0.75,2.5>, <0.35,1.1,2.5>, 0.08 pigment { color Blue } }
cone { <-1.5,0,3.5>, 0.4, <-1.5,1.5,3.5>, 0.05 pigment { color rgb <0.2,0.6,0.3> } normal { bumps 0.6 scale 0.05 } }
#for (I, 0, 9)
  box { <0.8+I*0.12,1.0,5.7>, <0.9+I*0.12,1.35+mod(I,3)*0.05,5.95> pigment { color rgb <0.3+mod(I,3)*0.2,0.2,0.4-mod(I,2)*0.2> } }
#end
box { <0.7,0.95,5.6>, <2.1,1.0,6> texture { T_Wood3 } }
'''
scene('vertical-misaligned-3px', 'a vertical misalignment: the right eye 3 pixels lower', (1440, 1080), 0.065, 3, 1.8, 6, ROOM,
      cam_y=1.3, f=1.0, post=['vshift:3'])
scene('vertical-misaligned-6px', 'a vertical misalignment: the right eye 6 pixels lower', (1600, 900), 0.065, 3, 1.8, 6, ROOM,
      cam_y=1.3, f=1.0, post=['vshift:6'])
# 9. a different exposure per eye
scene('exposure-differs-per-eye', 'a different exposure per eye (the right one stop darker, other gamma)', (1600, 1000), 0.065,
      3, 1.8, 6, ROOM, cam_y=1.4, f=1.1, post=['exposure:0.5:1.15'])
# 10 and 11. half-size pairs: each eye squeezed to half its width
GARDEN = '''
light_source { <10, 20, -10> color White }
sky_sphere { pigment { gradient y color_map { [0 color rgb <0.8,0.9,1>][1 color rgb <0.3,0.5,0.9>] } } }
plane { y, 0 pigment { color rgb <0.35,0.55,0.25> } normal { granite 0.5 scale 0.3 } }
#declare R = seed(3);
#for (I, 0, 25)
  #declare X = -12 + 24*rand(R); #declare Z = 4 + 30*rand(R);
  sphere { <X,0.6+rand(R),Z>, 0.6+0.6*rand(R) pigment { color rgb <0.15,0.4+0.3*rand(R),0.15> } normal { bumps 0.8 scale 0.1 } }
#end
box { <-1,0,5>, <1,1.2,7> pigment { color rgb <0.8,0.3,0.2> } }
cylinder { <2.5,0,6>, <2.5,2,6>, 0.3 pigment { color rgb 0.8 } }
'''
scene('half-size-2560x1080', 'a half-size pair (two 2560x1080 eyes stored 1280x1080)', (2560, 1080), 0.065, 8, 3.5, 40, GARDEN,
      cam_y=1.6, f=1.0, post=['half'])
scene('half-size-scope-2.39', 'a half-size pair (two 2.39:1 eyes stored at half width)', (2390, 1000), 0.065, 8, 3.5, 40,
      GARDEN, cam_y=1.4, f=0.9, post=['half'])
# 12. a bookshelf: repeating books
scene('bookshelf-repeating-books', 'a bookshelf (repeating books, close)', (1440, 1080), 0.065, 2, 1.2, 2.6, '''
light_source { <0, 2.5, -1> color White }
light_source { <-2, 1.5, -1> color White*0.4 shadowless }
plane { z, 2.5 pigment { color rgb <0.4,0.3,0.2> } }
#for (S, 0, 3)
  box { <-1.5,0.1+S*0.5,1.8>, <1.5,0.13+S*0.5,2.5> texture { T_Wood7 } }
  #for (I, 0, 39)
    box { <-1.45+I*0.072,0.13+S*0.5,1.9+mod(I*7+S,5)*0.03>, <-1.39+I*0.072,0.45+S*0.5-mod(I*3+S,4)*0.02,2.4>
      pigment { color rgb <0.2+mod(I,4)*0.18,0.15+mod(I*2+S,3)*0.2,0.2+mod(I+S,5)*0.12> } }
  #end
#end
''', cam_y=1.0, f=1.0)
# 13. city facades: repeating windows
scene('city-facades-windows', 'city facades (rows of identical windows)', (1920, 1080), 0.065, 25, 12, 120, '''
light_source { <-40, 80, -30> color White }
sky_sphere { pigment { color rgb <0.6,0.75,0.95> } }
plane { y, 0 pigment { color rgb 0.35 } }
#for (B, 0, 5)
  #declare X0 = -30 + B*11; #declare Z0 = 20 + mod(B*13,25);
  box { <X0,0,Z0>, <X0+9,18+mod(B*7,12),Z0+8> pigment { color rgb <0.7+mod(B,2)*0.1,0.65,0.6> } }
  #for (Fy, 0, 7)
    #for (Fx, 0, 3)
      box { <X0+0.8+Fx*2.1,1.5+Fy*2.2,Z0-0.05>, <X0+1.9+Fx*2.1,2.9+Fy*2.2,Z0+0.01> pigment { color rgb <0.2,0.25,0.35> } finish { reflection 0.3 } }
    #end
  #end
#end
''', cam_y=1.7, f=1.2)
# 14. macro: close objects, a large disparity
scene('macro-close-large-disparity', 'macro (close objects, a large disparity)', (1600, 1000), 0.03, 0.35, 0.22, 0.8, '''
light_source { <0.5, 1, -0.5> color White }
light_source { <-0.5, 0.4, -0.3> color White*0.4 shadowless }
plane { y, 0 pigment { color rgb <0.9,0.88,0.8> } normal { bumps 0.2 scale 0.01 } }
sphere { <0,0.04,0.25>, 0.04 pigment { color Red } finish { phong 0.9 } }
sphere { <0.07,0.03,0.33>, 0.03 pigment { color Orange } finish { phong 0.9 } }
box { <-0.12,0,0.4>, <-0.05,0.07,0.47> rotate y*20 pigment { color Blue } }
cylinder { <0.12,0,0.55>, <0.12,0.12,0.55>, 0.025 pigment { color Green } }
torus { 0.03, 0.008 rotate x*90 translate <-0.02,0.03,0.6> pigment { Gold } finish { metallic phong 1 } }
''', cam_y=0.12, f=1.0)
# 15. objects in front of the screen (popped)
scene('popped-objects-in-front', 'objects in front of the screen plane (crossed disparity)', (1920, 1080), 0.065, 6, 1.2, 15, '''
light_source { <3, 8, -5> color White }
sky_sphere { pigment { color rgb <0.3,0.35,0.45> } }
plane { y, 0 pigment { checker color rgb 0.7 color rgb 0.3 scale 1 } }
plane { z, 15 pigment { color rgb <0.5,0.6,0.7> } normal { bumps 0.2 scale 0.3 } }
sphere { <-0.4,1.4,1.4>, 0.25 pigment { color Red } finish { phong 0.9 } }
sphere { <0.5,1.6,2>, 0.3 pigment { color Yellow } finish { phong 0.9 } }
box { <-1,0,6>, <1,1.5,7> pigment { color rgb <0.2,0.5,0.8> } }
''', cam_y=1.6, f=1.0)
# 16. glossy spheres on a checker floor
scene('glossy-spheres-checker', 'glossy spheres on a checker floor (reflections per eye)', (1440, 1080), 0.065, 5, 2, 30, '''
light_source { <-5, 10, -5> color White }
light_source { <5, 5, -3> color White*0.5 }
sky_sphere { pigment { gradient y color_map { [0 color rgb 1][1 color rgb <0.4,0.5,0.8>] } } }
plane { y, 0 pigment { checker color rgb 0.9 color rgb 0.15 } finish { reflection 0.2 } }
sphere { <-1.5,1,5>, 1 pigment { color rgb <0.8,0.1,0.1> } finish { reflection 0.4 phong 1 } }
sphere { <1.2,0.7,4>, 0.7 pigment { color rgb 0.9 } finish { reflection 0.8 metallic } }
sphere { <0.2,0.5,8>, 0.5 pigment { color rgb <0.1,0.3,0.9> } finish { reflection 0.3 phong 1 } }
''', cam_y=1.4, f=1.1)
# 17. mostly sky: nearly empty
scene('mostly-sky-horizon', 'mostly sky (a horizon and a few hills, nearly empty)', (1920, 1080), 0.065, 200, 50, 2000, '''
light_source { <100, 300, -200> color White }
sky_sphere { pigment { gradient y color_map { [0 color rgb <0.85,0.9,1>][0.3 color rgb <0.4,0.6,0.95>] } } }
plane { y, 0 pigment { color rgb <0.4,0.5,0.3> } }
#for (I, 0, 6)
  sphere { <-600+I*200, -80, 900+mod(I*170,500)>, 160 pigment { color rgb <0.35,0.45,0.3> } }
#end
''', cam_y=2.0, f=1.0)
# 18. a sign with text in a scene (text must not count against a pair)
scene('text-sign-in-scene', 'a scene with a sign of text (letters at depth)', (1600, 900), 0.065, 4, 2, 20, '''
light_source { <-3, 6, -6> color White }
light_source { <3, 3, -4> color White*0.5 shadowless }
sky_sphere { pigment { color rgb <0.7,0.8,0.9> } }
plane { y, 0 pigment { color rgb <0.5,0.45,0.4> } normal { granite 0.3 scale 0.2 } }
box { <-2.2,1.2,4>, <2.2,2.6,4.1> pigment { color rgb 0.95 } }
text { ttf "timrom.ttf" "OPEN DAILY 9 TO 5" 0.05, 0 scale 0.32 translate <-2.0,2.1,3.98> pigment { color rgb <0.1,0.1,0.4> } }
text { ttf "cyrvetic.ttf" "Fresh bread, coffee and books" 0.05, 0 scale 0.2 translate <-2.0,1.5,3.98> pigment { color rgb <0.5,0.1,0.1> } }
cylinder { <-2,0,4.05>, <-2,1.2,4.05>, 0.05 pigment { color rgb 0.3 } }
cylinder { <2,0,4.05>, <2,1.2,4.05>, 0.05 pigment { color rgb 0.3 } }
box { <-5,0,12>, <5,4,13> pigment { color rgb <0.6,0.4,0.3> } normal { bumps 0.3 scale 0.1 } }
''', cam_y=1.6, f=1.0)
# 19. grass: fine noise texture everywhere
scene('grass-fine-texture', 'grass (a fine texture everywhere)', (1440, 1080), 0.065, 4, 1.5, 12, '''
light_source { <5, 10, -5> color White }
sky_sphere { pigment { color rgb <0.7,0.8,1> } }
plane { y, 0 pigment { granite color_map { [0 color rgb <0.1,0.3,0.05>][1 color rgb <0.4,0.7,0.2>] } scale 0.02 } normal { granite 1 scale 0.02 } }
#declare R = seed(11);
#for (I, 0, 400)
  #declare X = -6 + 12*rand(R); #declare Z = 1.5 + 10*rand(R);
  cone { <X,0,Z>, 0.01, <X+0.05*(rand(R)-0.5),0.15+0.15*rand(R),Z>, 0 pigment { color rgb <0.2,0.5+0.3*rand(R),0.1> } }
#end
''', cam_y=0.8, f=1.0)
# 20. sand dunes: smooth, little texture
scene('sand-dunes-smooth', 'sand dunes (smooth slopes, little texture)', (1920, 1080), 0.065, 30, 8, 300, '''
light_source { <-200, 100, -50> color rgb <1,0.95,0.85> }
sky_sphere { pigment { gradient y color_map { [0 color rgb <0.95,0.85,0.7>][0.4 color rgb <0.5,0.65,0.9>] } } }
height_field { function 256, 256 { 0.5+0.25*sin(x*12)*cos(y*7)+0.15*sin((x+y)*23) } smooth
  scale <600, 25, 600> translate <-300, -8, 0> pigment { color rgb <0.85,0.7,0.45> } normal { ripples 0.15 scale 3 } }
''', cam_y=6, f=1.0)
# 21. a symmetric corridor
scene('symmetric-corridor', 'a corridor symmetric about its middle', (1600, 1000), 0.065, 6, 2, 40, '''
light_source { <0, 2.8, 2> color White fade_distance 5 fade_power 1 }
light_source { <0, 2.8, 14> color White fade_distance 5 fade_power 1 }
light_source { <0, 1.6, -2> color White*0.3 shadowless }
plane { y, 0 pigment { checker color rgb 0.7 color rgb 0.5 scale 0.6 } }
plane { y, 3 pigment { color rgb 0.9 } }
plane { x, -1.5 pigment { color rgb <0.8,0.75,0.6> } }
plane { x, 1.5 pigment { color rgb <0.8,0.75,0.6> } }
plane { z, 40 pigment { color rgb 0.3 } }
#for (I, 0, 8)
  box { <-1.51,0,3+I*4>, <-1.45,2.1,4+I*4> pigment { color rgb <0.4,0.25,0.15> } }
  box { <1.45,0,3+I*4>, <1.51,2.1,4+I*4> pigment { color rgb <0.4,0.25,0.15> } }
#end
''', cam_y=1.6, f=1.0)
# 22. something moved between the two exposures (one camera, two shots)
scene('moved-between-shots', 'two shots from one camera, a ball moved between them', (1440, 1080), 0.065, 3, 1.8, 6, ROOM +
      '#ifdef (RightEye) sphere { <0.45,1.3,3.2>, 0.12 pigment { Magenta } } #else sphere { <0.25,1.25,3.2>, 0.12 pigment { Magenta } } #end\n',
      cam_y=1.3, f=1.0)
# 23. a wide baseline over a landscape (hyperstereo)
scene('hyperstereo-landscape', 'hyperstereo (a 2 m baseline over hills)', (1920, 1080), 2.0, 400, 120, 3000, '''
light_source { <-1000, 2000, -500> color White }
sky_sphere { pigment { gradient y color_map { [0 color rgb <0.85,0.9,1>][0.3 color rgb <0.35,0.55,0.9>] } } }
height_field { function 256, 256 { 0.3+0.3*sin(x*9)*sin(y*5)+0.2*sin(x*31+y*17)*0.5 } smooth
  scale <6000, 180, 4000> translate <-3000, -40, 100> pigment { gradient y color_map { [0 color rgb <0.3,0.45,0.2>][0.7 color rgb <0.45,0.4,0.3>][1 color rgb 1] } scale 180 } normal { granite 0.4 scale 20 } }
''', cam_y=60, f=1.2)
# 24. dark and noisy: a dim interior with sensor noise per eye
scene('dim-interior-noisy', 'a dim interior with sensor noise in each eye', (1600, 900), 0.065, 3, 1.8, 6, ROOM.replace('color White }', 'color White*0.25 }'),
      cam_y=1.4, f=1.0, post=['noise:10'])
# 25. a JPEG pair (compression differs per eye)
scene('jpeg-garden-q70', 'a JPEG pair (quality 70, compression differs per eye)', (1600, 1200), 0.065, 8, 3.5, 40, GARDEN,
      cam_y=1.6, f=1.0, jpeg=70)

listing = []
for name, s in SCENES.items():
    if only and name not in only:
        continue
    W, H = s['eye']
    f, b, conv = s['f'], s['base'], s['conv']
    fpx = f * H  # pixels per unit at distance 1: the right vector is W/H long for W pixels
    shift = int(round(fpx * b / conv))  # the convergence crop
    eyes = []
    for e, dx in (('L', -b / 2), ('R', b / 2)):
        Wr = W + shift
        pov = os.path.join(work, f'{name}-{e}.pov')
        with open(pov, 'w') as fh:
            fh.write(COMMON + ('#declare RightEye = 1;\n' if e == 'R' else ''))
            fh.write(f'camera {{ perspective location <{dx}, {s["cam_y"]}, {s["cam_z"]}> direction <0,0,{f}> right <{Wr / H},0,0> up <0,1,0> }}\n')
            fh.write(s['body'])
        png = os.path.join(work, f'{name}-{e}.png')
        r = subprocess.run(['povray', f'+I{pov}', f'+O{png}', f'+W{Wr}', f'+H{H}', '+A0.1', '+AM2', '+R2', '+Q9', '-D', '+WT4',
                            '-V', '+FN'], capture_output=True, text=True)
        if r.returncode != 0:
            print(name, e, 'povray failed', r.stderr[-800:])
            sys.exit(1)
        im = Image.open(png).convert('RGB')
        # the left eye loses its first SHIFT columns, the right eye its last: the convergence distance gets 0 disparity
        im = im.crop((shift, 0, shift + W, H)) if e == 'L' else im.crop((0, 0, W, H))
        eyes.append(np.asarray(im).astype(np.float32))
    L, R = eyes
    rng = np.random.default_rng(1311)
    note = []
    for p in s['post']:
        k = p.split(':')
        if k[0] == 'noise':
            sd = float(k[1])
            L = L + rng.normal(0, sd, L.shape)
            R = R + rng.normal(0, sd, R.shape)
            note.append(f'independent noise sd {sd:g} in each eye')
        elif k[0] == 'vshift':
            v = int(k[1])
            R = np.concatenate([np.repeat(R[:1], v, axis=0), R[:-v]], axis=0)
            note.append(f'right eye {v} px lower')
        elif k[0] == 'exposure':
            g, gam = float(k[1]), float(k[2])
            R = 255 * (np.clip(R / 255 * g, 0, 1) ** gam)
            note.append(f'right eye x{g:g} exposure, gamma {gam:g}')
        elif k[0] == 'half':
            note.append('each eye squeezed to half its width')
    Li = Image.fromarray(np.clip(L, 0, 255).astype(np.uint8))
    Ri = Image.fromarray(np.clip(R, 0, 255).astype(np.uint8))
    if 'half' in s['post']:
        Li = Li.resize((W // 2, H), Image.Resampling.LANCZOS)
        Ri = Ri.resize((W // 2, H), Image.Resampling.LANCZOS)
    pair = Image.new('RGB', (Li.width * 2, H))
    pair.paste(Li, (0, 0))
    pair.paste(Ri, (Li.width, 0))
    ext = 'jpg' if s['jpeg'] else 'png'
    dst = os.path.join(out, f'pov-{name}-{pair.width}x{pair.height}.{ext}')
    if s['jpeg']:
        pair.save(dst, quality=s['jpeg'])
        note.append(f'JPEG quality {s["jpeg"]}')
    else:
        pair.save(dst)
    dn = fpx * b / s['near'] - shift
    df = fpx * b / s['far'] - shift
    scale = 0.5 if 'half' in s['post'] else 1.0
    line = (f'{os.path.basename(dst)}\t{s["kind"]}\teye {W}x{H}\tbaseline {b:g}\tconvergence {conv:g}\t'
            f'disparity near {dn * scale:+.1f} px far {df * scale:+.1f} px\t{"; ".join(note) or "-"}')
    print(line)
    listing.append(line)
    sys.stdout.flush()
open(os.path.join(out, 'pov-pairs.tsv'), 'w').write('\n'.join(listing) + '\n')
print(f'pairs rendered: {len(listing)}')
