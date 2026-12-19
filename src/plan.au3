#include-once
Global $objectArt[256],$artCourse=-1
Func _IndexArt($course)
 If $course=$artCourse Then Return
 For $j=0 To 255
  If $objectArt[$j] Then _GDIPlus_ImageDispose($objectArt[$j])
  $objectArt[$j]=0
 Next
 $artCourse=$course
 If $course<0 Or $course>17 Then Return
 Local $dir=@ScriptDir & "\..\apercus-objets\" & StringFormat("%02d",$course) & "\"
 Local $keys=StringSplit(IniRead($dir&"types.ini","types","codes",""),"|",2)
 For $key In $keys
  If StringRegExp($key,"^[a-fA-F0-9]{2}$") Then $objectArt[Dec($key)]=_GDIPlus_ImageLoadFromFile($dir & $key & ".bmp")
 Next
EndFunc
Global $loopView,$closeFit=False
Global $mapG,$mapBmp,$mapWork,$mapLand,$mapPrev,$mapNext,$mapZoom,$mapPaint,$mapNote,$mapHint
Global $zoomed=False,$stamping=False,$stampC,$stampS,$stampL
Global $px[257],$pyMap[257],$heightMap[257],$works[256],$mapScale=1
Global $hist[128][3],$histN=0,$histPos=0,$mapPen,$mapBrush
Global $turns[7]=[6,4,2,0,-2,-4,-6]
#include "pose-carte.au3"
#include "fond.au3"
Func _InitMap()
 $board=_VScreen(12,50,1096,522)
 $mapBmp=_GDIPlus_BitmapCreateFromScan0(1096,522)
 $mapG=_GDIPlus_ImageGetGraphicsContext($mapBmp)
 $mapPrev=GUICtrlCreateButton("‹   Précédent",12,586,101,32)
 $mapNext=GUICtrlCreateButton("Suivant   ›",117,586,89,32)
 $mapZoom=GUICtrlCreateButton("Zoom local",210,586,89,32)
 $mapPaint=GUICtrlCreateButton("Copier la pièce",303,586,113,32)
 $mapLand=GUICtrlCreateButton("Paysage…",420,586,94,32)
 $mapWork=GUICtrlCreateButton("Détails ouvrages…",518,586,134,32)
 $loopView=GUICtrlCreateCheckbox("Vue bouclée",655,589,110,26)
 GUICtrlSetState($loopView,$GUI_CHECKED)
 GUICtrlSetTip($loopView,"Répartir l’écart de fermeture sur le dessin uniquement, quand la forme le permet.")
 $fondBtn=GUICtrlCreateButton("Plan de fond…",772,586,165,32)
 $mapNote=GUICtrlCreateLabel("",958,594,149,24)
 $mapHint=GUICtrlCreateLabel("",12,636,1094,28)
 GUICtrlSetColor($mapHint,0x354A58)
 GUICtrlSetFont($mapHint,10,400,0,"Segoe UI")
 GUICtrlSetTip($mapPaint,"Reprendre la courbe, la pente et les voies sur d’autres segments.")
 GUICtrlSetTip($backBtn,"Annuler la dernière modification du plan")
 GUICtrlSetTip($redoBtn,"Rétablir la dernière modification du plan")
EndFunc
Func _BoardName()
 Local $name=StringRegExpReplace($path,"^.*[\\/]","")
 If $dirty Then $name &= "  *"
 GUICtrlSetData($header,$name & "    /    " & $count & " segments")
EndFunc
Func _ViewMode()
 _PlanMode(0)
 $onMap=Not $onMap
 $stamping=False
 Local $hide=$GUI_HIDE,$show=$GUI_SHOW
 If Not $onMap Then
  $hide=$GUI_SHOW
  $show=$GUI_HIDE
 EndIf
 For $j=$board To $mapHint
  GUICtrlSetState($j,$show)
 Next
 For $j=$warn To $detailEnd
  If $j<>$forest And $j<>$tunnel Then GUICtrlSetState($j,$hide)
 Next
 For $j=0 To $count-1
  If $timeline[$j] Then GUICtrlSetState($timeline[$j],$hide)
 Next
 GUICtrlSetData($toggle,$onMap ? "Tableau" : "Plan du circuit")
 _Refresh()
 If Not $onMap And $count Then _GUICtrlListView_EnsureVisible($table,$selected)
 _Timeline()
EndFunc
Func _CapturePiece($i)
 Local $str=$curve[$i]&","&$slope[$i]&","&$lanes[$i]
 For $j=0 To 3
  $str &= "," & $hazard[$i][$j]
 Next
 Return $str
EndFunc
Func _Remember($i,$prev)
 _RecordChange($i,$prev,_CapturePiece($i))
EndFunc
Func _RecordChange($i,$prev,$now)
 If $prev=$now Then Return
 If $histPos=128 Then
  For $a=1 To 127
   For $b=0 To 2
    $hist[$a-1][$b]=$hist[$a][$b]
   Next
  Next
  $histPos=127
 EndIf
 $hist[$histPos][0]=$i
 $hist[$histPos][1]=$prev
 $hist[$histPos][2]=$now
 $histPos+=1
 $histN=$histPos
 $dirty=True
EndFunc
Func _StepHistory($undo)
 If ($undo And $histPos=0) Or (Not $undo And $histPos=$histN) Then Return
 If $undo Then $histPos-=1
 Local $i=$hist[$histPos][0],$val=$hist[$histPos][($undo ? 1 : 2)]
 If $i=-1 Then
  _RestoreWork($val)
  $i=$selected
 ElseIf $i=-3 Then
  _UseCurves($val)
  $i=$selected
 ElseIf $i=-2 Then
  _RestoreGate($val)
  $i=$selected
 Else
  Local $a=StringSplit($val,",",2)
  $curve[$i]=Number($a[0])
  $slope[$i]=Number($a[1])
  $lanes[$i]=Number($a[2])
  For $j=0 To 3
   $hazard[$i][$j]=$a[3+$j]
  Next
 EndIf
 _PlanMode($modePlan)
 If Not $undo Then $histPos+=1
 $dirty=True
 $stamping=False
 _Refresh()
 _SelectPiece($i)
EndFunc
Func _SelectPiece($i,$put=False)
 If $i<0 Or $i>=$count Then Return
 $selected=$i
 If $put And $stamping Then
  Local $old=_CapturePiece($i)
  $curve[$i]=$stampC
  $slope[$i]=$stampS
  $lanes[$i]=$stampL
  _Remember($i,$old)
 EndIf
 _Fields()
 _Timeline()
EndFunc
Func _MapClick($x,$y)
 Local $i=-1,$s=$selected,$prev=_CapturePiece($s)
 If $x>=0 And $x<768 Then
  If $y<38 Then
   _TabPlan($x,$y)
   Return
  EndIf
  Local $pos=_SnapPlan($x,$y)
  If $pos<0 Then Return
  If $modePlan Then
   If $zoomed And $y>=432 Then $focusPlan=Int($pos/16)
   _PlanClick($pos)
  Else
   _SelectPiece(Int($pos/16),True)
  EndIf
  Return
 EndIf
 If $modePlan Then
  _PanelClick($x,$y)
  Return
 EndIf
 If $x<794 Or $x>=1081 Then Return
 $i=Int(($x-794)/41)
 If $y>=110 And $y<169 Then
  $curve[$s]=$turns[$i]
 ElseIf $y>=182 And $y<209 Then
  If $x<865 And $curve[$s]>-6 Then $curve[$s]-=1
  If $x>=1010 And $curve[$s]<6 Then $curve[$s]+=1
 ElseIf $y>=251 And $y<298 Then
  $slope[$s]=$i-3
 ElseIf $y>=339 And $y<391 Then
  $lanes[$s]=1+Int(($x-794)/72)
 ElseIf $y>=435 And $y<483 Then
  _PickHazard(Int(($x-794)/72))
  If _Commit() Then _Fields()
  $stamping=False
  _DrawBoard()
  Return
 Else
  Return
 EndIf
 $stamping=False
 _Remember($s,$prev)
 _SelectPiece($s)
EndFunc

; A VTC stores ordered road sections, not a square coordinate per piece.
; Integrate headings for the schematic only. Keep the two endpoints separate.
Func _LayoutMap()
 Local $angle=-0.42,$delta,$lowX=0,$highX=0,$lowY=0,$highY=0,$i
 $px[0]=0
 $pyMap[0]=0
 $heightMap[0]=0
 For $i=0 To $count-1
  $delta=-$curve[$i]*0.04712389
  $px[$i+1]=$px[$i]+Cos($angle+$delta/2)
  $pyMap[$i+1]=$pyMap[$i]+Sin($angle+$delta/2)
  $heightMap[$i+1]=$heightMap[$i]+$slope[$i]
  $angle+=$delta
  $works[$i]=""
 Next
 ; Quantised curvature does not store a closed 2D course. Display correction
 ; is optional and limited to near-loops. It never writes to the VTC.
 Local $gapX=$px[$count],$gapY=$pyMap[$count],$turnAngle=Abs($angle+0.42)
 Local $fits=($turnAngle>5.2 And $turnAngle<7.4 And Sqrt($gapX^2+$gapY^2)<$count*0.18)
 GUICtrlSetState($loopView,($fits ? $GUI_ENABLE : $GUI_DISABLE))
 $closeFit=($fits And GUICtrlRead($loopView)=$GUI_CHECKED)
 If $closeFit Then
  For $i=1 To $count
   $px[$i]-=$gapX*$i/$count
   $pyMap[$i]-=$gapY*$i/$count
  Next
 EndIf
 Local $cx=0,$cy=0,$xx=0,$xy=0,$yy=0
 For $i=0 To $count
  $cx+=$px[$i]/($count+1)
  $cy+=$pyMap[$i]/($count+1)
 Next
 For $i=0 To $count
  $xx+=($px[$i]-$cx)^2
  $xy+=($px[$i]-$cx)*($pyMap[$i]-$cy)
  $yy+=($pyMap[$i]-$cy)^2
 Next
 Local $turn=0
 If Abs($xx-$yy)>0.001 Then $turn=-ATan(2*$xy/($xx-$yy))/2
 If $yy>$xx Then $turn+=1.57079633
 $turn-=0.16
 If $fondImg Then $turn=$fondBearing
 For $i=0 To $count
  Local $a=$px[$i],$b=$pyMap[$i]
  $px[$i]=$a*Cos($turn)-$b*Sin($turn)
  $pyMap[$i]=($a*Sin($turn)+$b*Cos($turn))*0.72-0.045*($heightMap[$i]-($closeFit ? $heightMap[$count]*$i/$count : 0))
  If $fondImg Then $pyMap[$i]=$a*Sin($turn)+$b*Cos($turn)
  If $px[$i]<$lowX Then $lowX=$px[$i]
  If $px[$i]>$highX Then $highX=$px[$i]
  If $pyMap[$i]<$lowY Then $lowY=$pyMap[$i]
  If $pyMap[$i]>$highY Then $highY=$pyMap[$i]
 Next
 $mapScale=691/($highX-$lowX+0.01)
 If $mapScale*($highY-$lowY)>312 Then $mapScale=312/($highY-$lowY)
 If $mapScale>42 Then $mapScale=42
 $cx=($lowX+$highX)/2
 $cy=($lowY+$highY)/2
 If $zoomed Then
  $mapScale=38
  Local $focus=(($modePlan And $focusPlan>=0) ? $focusPlan : $selected)
  $cx=($px[$focus]+$px[$focus+1])/2
  $cy=($pyMap[$focus]+$pyMap[$focus+1])/2
 EndIf
 For $i=0 To $count
  $px[$i]=384+($px[$i]-$cx)*$mapScale
  $pyMap[$i]=226+($pyMap[$i]-$cy)*$mapScale
 Next
 Local $rows=StringSplit(_WorkText(),@LF,2)
 For $row In $rows
  Local $parts=StringSplit($row,"|",2)
  If UBound($parts)<3 Then ContinueLoop
  For $i=0 To $count-1
   If ($i+1)*16>Number($parts[1]) And $i*16<Number($parts[2]) Then $works[$i]=$parts[0]
  Next
 Next
EndFunc
Func _Box($x,$y,$w,$h,$c)
 _GDIPlus_BrushSetSolidColor($mapBrush,BitOR(0xFF000000,$c))
 _GDIPlus_GraphicsFillRect($mapG,$x,$y,$w,$h,$mapBrush)
EndFunc
Func _Stroke($x,$y,$u,$v,$c,$size=1)
 _GDIPlus_PenSetColor($mapPen,BitOR(0xFF000000,$c))
 _GDIPlus_PenSetWidth($mapPen,$size)
 _GDIPlus_GraphicsDrawLine($mapG,$x,$y,$u,$v,$mapPen)
EndFunc
Func _Dot($x,$y,$r,$c)
 _GDIPlus_BrushSetSolidColor($mapBrush,BitOR(0xFF000000,$c))
 _GDIPlus_GraphicsFillEllipse($mapG,$x-$r,$y-$r,$r*2,$r*2,$mapBrush)
EndFunc
Func _TypeAt($text,$x,$y,$size=9,$c=0xE9F1F4,$bold=0)
 _GDIPlus_GraphicsDrawString($mapG,$text,$x,$y,($bold ? "Segoe UI Semibold" : "Segoe UI"),$size,0,BitOR(0xFF000000,$c))
EndFunc
Func _Pine($x,$y)
 _Stroke($x-4,$y+2,$x+3,$y+2,0x457359,3)
 _Box($x-1,$y-6,2,7,0x6E5431)
 For $j=0 To 2
  _Stroke($x-4+$j,$y-4-3*$j,$x,$y-10-3*$j,0x164F42,3)
  _Stroke($x,$y-10-3*$j,$x+4-$j,$y-4-3*$j,0x236147,3)
  _Stroke($x-3+$j,$y-5-3*$j,$x,$y-11-3*$j,0x439256,2)
 Next
EndFunc
Func _MapLandArt()
 _GDIPlus_GraphicsSetClipRect($mapG,0,38,768,380)
 _Box(0,38,768,380,0x78AB78)
 For $k=-24 To 24
  _Stroke(0,38+$k*23,768,422+$k*23,0x87B681)
  _Stroke(0,38+$k*23,768,-346+$k*23,0x87B681)
 Next

 If $fondImg Then _RenderFond()
 Local $i,$x1,$y1,$x2,$y2,$w,$c,$prevKind=""
 For $i=0 To $count-1
  $x1=($px[$i]+$px[$i+1])/2
  $y1=($pyMap[$i]+$pyMap[$i+1])/2
  If $works[$i]="bois" Then
   _Pine($x1-13,$y1-10)
   _Pine($x1+15,$y1+12)
   _Pine($x1-19,$y1+7)
  EndIf
 Next
 For $pass=0 To 3
  For $i=0 To $count-1
   $x1=$px[$i]
   $x2=$px[$i+1]
   $y1=$pyMap[$i]
   $y2=$pyMap[$i+1]
   $w=4+2*$lanes[$i]
   If $zoomed Then $w*=1.6
   If $fondImg And $fondOpacity>0 Then
    If $pass=0 Then ContinueLoop
    $w=($zoomed ? 5 : 2)
   EndIf
   Switch $pass
    Case 0
     _Stroke($x1+1,$y1+4,$x2+1,$y2+4,0x456E57,$w+5)
    Case 1
     $c=0xF5E9CE
     If $works[$i]="pont" Then $c=0x56DBFC
     If $works[$i]="bois" Then $c=0x1B6343
     If $works[$i]="tunnel" Then $c=0x9E98BC
     If $fondImg And $fondOpacity>0 And $works[$i]="" Then $c=0x13CCDB
     _Stroke($x1,$y1,$x2,$y2,$c,$w+4)
    Case 2
     $c=0x34414B
     If $works[$i]="tunnel" Then $c=0x191C30
     If $works[$i]="pont" Then $c=0x216181
     _Stroke($x1,$y1,$x2,$y2,$c,$w)
    Case 3
     _Stroke($x1,$y1,$x1+($x2-$x1)*0.46,$y1+($y2-$y1)*0.46,0xF0ECDA,1.3)
     If $zoomed Then
      Local $dx=$x2-$x1,$dy=$y2-$y1,$len=Sqrt($dx*$dx+$dy*$dy)
      _Stroke($x1-$dy*11/$len,$y1+$dx*11/$len,$x1+$dy*11/$len,$y1-$dx*11/$len,0x82949C,1)
     EndIf
     If $works[$i]="pont" And Mod($i,2)=0 Then
      _Stroke($x1,$y1,$x1,$y1-24,0xFBFAEA,2)
      _Stroke($x1,$y1-22,$x2,$y2,0xFFFFFF,1)
      If $i>0 Then _Stroke($x1,$y1-22,$px[$i-1],$pyMap[$i-1],0xFFFFFF,1)
     EndIf
     If $works[$i]<>"" And $works[$i]<>$prevKind Then
      _Box($x1-23,$y1-40,49,17,0x15353F)
      _TypeAt(StringUpper($works[$i]),$x1-20,$y1-39,8,0xFFFFFF,1)
     EndIf
     $prevKind=$works[$i]
   EndSwitch
  Next
 Next
 For $i=0 To $count-1
  For $j=0 To 3
   Local $obj=StringLeft($hazard[$i][$j],2)
   If $obj="00" Then ContinueLoop
   Local $t=$j/4
   $x1=$px[$i]+($px[$i+1]-$px[$i])*$t
   $y1=$pyMap[$i]+($pyMap[$i+1]-$pyMap[$i])*$t
   If $obj="82" Then
    _Stroke($x1,$y1,$x1,$y1-22,0x192A36,2)
    For $r=0 To 2
     For $q=0 To 3
      _Box($x1+$q*4,$y1-23+$r*4,4,4,(Mod($r+$q,2)=0 ? 0xFFFFFF : 0x192A36))
     Next
    Next
   Else
    _Dot($x1,$y1,2.4,0x172A32)
    _Dot($x1,$y1,1.6,0xFFAC66)
   EndIf
  Next
 Next
 ; Distinct endpoints even when the heading sketch does not close.
 Local $dist=Sqrt(($px[0]-$px[$count])^2+($pyMap[0]-$pyMap[$count])^2)
 If $dist>24 Then
  _Dot($px[$count],$pyMap[$count],6,0xF5E9CE)
  _Dot($px[$count],$pyMap[$count],4,0x203443)
  _Box($px[$count]-14,$pyMap[$count]+10,29,17,0x15353F)
  _TypeAt("FIN",$px[$count]-11,$pyMap[$count]+11,8,0xFFFFFF,1)
 EndIf
 For $j=6 To $count-1 Step 16
  Local $ax=$px[$j],$ay=$pyMap[$j],$vx=$px[$j+1]-$ax,$vy=$pyMap[$j+1]-$ay,$norm=Sqrt($vx*$vx+$vy*$vy)
  If $norm<3 Then ContinueLoop
  $vx/= $norm
  $vy/= $norm
  _Stroke($ax-3*$vx-3*$vy,$ay-3*$vy+3*$vx,$ax+2*$vx,$ay+2*$vy,0xFEFEFF,2)
  _Stroke($ax-3*$vx+3*$vy,$ay-3*$vy-3*$vx,$ax+2*$vx,$ay+2*$vy,0xFEFEFF,2)
 Next
 $i=$selected
 $x1=$px[$i]
 $x2=$px[$i+1]
 $y1=$pyMap[$i]
 $y2=$pyMap[$i+1]
 If $modePlan Then
  Local $cxMark=($x1+$x2)/2,$cyMark=($y1+$y2)/2
  _GDIPlus_PenSetColor($mapPen,0xFFFFCE55)
  _GDIPlus_PenSetWidth($mapPen,2.4)
  _GDIPlus_GraphicsDrawEllipse($mapG,$cxMark-11,$cyMark-11,22,22,$mapPen)
  If $modePlan=1 Then
   _MapIcons()
   For $nSlot=0 To 3
    Local $sx=$x1+($x2-$x1)*$nSlot/4,$sy=$y1+($y2-$y1)*$nSlot/4
    _Dot($sx,$sy,2.2,($hazard[$i][$nSlot]="0000" ? 0xBDD2DF : 0xFF9856))
    If $nSlot=$slotPlan Then _Dot($sx,$sy,3,0xFFCE55)
   Next
  EndIf
  _GDIPlus_GraphicsResetClip($mapG)
  Return
 EndIf
 _Stroke($x1,$y1,$x2,$y2,0x202B35,17)
 _Stroke($x1,$y1,$x2,$y2,0xFFCA49,13)
 _Dot($x2,$y2,3.8,0xFFFFFF)
 Local $mx=($x1+$x2)/2,$my=($y1+$y2)/2
 Local $tagY=($my<83 Or $selected=0 ? 17 : -38)
 _Stroke($mx,$my,$mx,$my+$tagY+10,0xFFCA49,2)
 _Box($mx-19,$my+$tagY,38,21,0xFFCA49)
 _TypeAt(StringFormat("%03d",$selected),$mx-13,$my+$tagY+1,10,0x1C2A34,1)
 _GDIPlus_GraphicsResetClip($mapG)
EndFunc
Func _Profile()
 Local $lo=0,$hi=0,$i
 For $i=0 To $count
  If $heightMap[$i]<$lo Then $lo=$heightMap[$i]
  If $heightMap[$i]>$hi Then $hi=$heightMap[$i]
 Next
 If $lo=$hi Then $hi+=1
 _TypeAt("RELIEF",14,425,8,0xA8C3D0,1)
 _TypeAt("Départ",13,499,8,0xA8C3D0)
 _TypeAt("Fin du tour",689,499,8,0xA8C3D0)
 _TypeAt("Cliquez sur le profil pour atteindre un segment",486,423,9,0xA8C3D0)
 Local $step=736/$count
 For $i=0 To $count-1
  Local $x=16+$i*$step,$y=483-31*($heightMap[$i]-$lo)/($hi-$lo),$z=483-31*($heightMap[$i+1]-$lo)/($hi-$lo)
  _Box($x,$y,$step+1,495-$y,0x2F555C)
  _Stroke($x,$y,$x+$step,$z,0x8DE0BD,2)
  If $works[$i]<>"" Then _Box($x,491,$step+1,5,_WorkColor($works[$i]))
 Next
 Local $sel=16+$step*($selected+0.5)
 _Stroke($sel,445,$sel,497,0xFFCA49,2)
 _Dot($sel,446,4,0xFFCA49)
EndFunc
Func _ToolPanel()
 Local $s=$selected,$x,$y,$on,$ink,$i
 _Box(780,0,316,522,0x203443)
 _TypeAt("SEGMENT   " & StringFormat("%03d",$s),794,12,14,0xFFCE55,1)
 _TypeAt("sur " & $count,997,18,10,0xDCE8E8)
 _TypeAt("Positions  " & $s*16 & " – " & ($s*16+15),794,43,9,0xBCCFDA)
 _TypeAt("VIRAGE",794,82,9,0xE2ECF1,1)
 _TypeAt("gauche     ·     droit     ·     droite",907,82,9,0xA8C3D0)
 For $i=0 To 6
  $x=794+41*$i
  $on=$curve[$s]=$turns[$i]
  _Box($x,110,37,59,($on ? 0xFFCE55 : 0x355366))
  $ink=($on ? 0x192A34 : 0xEDF7FA)
  Local $offset=-$turns[$i]*2.2
  For $t=0 To 1
   _GDIPlus_PenSetColor($mapPen,($t=0 ? 0xFF111F29 : 0xFFF9F3DD))
   _GDIPlus_PenSetWidth($mapPen,($t=0 ? 9 : 1.5))
   _GDIPlus_GraphicsDrawBezier($mapG,$x+18,142,$x+18,129,$x+18,121,$x+18+$offset,116,$mapPen)
  Next
  _TypeAt(String(Abs($turns[$i])),$x+13,148,9,$ink,1)
  $on=$slope[$s]=$i-3
  _Box($x,251,37,47,($on ? 0xFFCE55 : 0x355366))
  $ink=($on ? 0x192A34 : 0xEDF7FA)
  _Stroke($x+7,264+($i-3)*2.5,$x+30,264-($i-3)*2.5,$ink,3)
  _TypeAt(StringFormat("%+d",$i-3),$x+8,275,9,$ink,1)
 Next
 _Box(794,182,68,27,0x355366)
 _Box(1010,182,68,27,0x355366)
 _TypeAt("− 1",816,185,10,0xFFFFFF,1)
 _TypeAt("+ 1",1032,185,10,0xFFFFFF,1)
 _TypeAt("Courbure  " & StringFormat("%+d",$curve[$s]),892,186,10)
 _TypeAt("PENTE",794,224,9,0xE2ECF1,1)
 _TypeAt("descente      ·      plat      ·      montée",873,224,9,0xA8C3D0)
 _TypeAt("VOIES EN ENTRÉE",794,313,9,0xE2ECF1,1)
 _TypeAt("OBJETS",794,406,9,0xE2ECF1,1)
 _TypeAt("4 emplacements par segment",898,406,9,0xA8C3D0)
 For $i=0 To 3
  $x=794+72*$i
  $on=$lanes[$s]=$i+1
  _Box($x,339,67,52,($on ? 0xFFCE55 : 0x355366))
  _Box($x+27-$i*5,344,12+$i*10,23,0x152430)
  For $j=1 To $i
   _Box($x+27-$i*5+$j*10,344,2,8,0xFFFFFF)
   _Box($x+27-$i*5+$j*10,357,2,8,0xFFFFFF)
  Next
  _TypeAt(String($i+1),$x+28,369,9,($on ? 0x192A34 : 0xEDF7FA),1)
  Local $obj=$hazard[$s][$i]
  _Box($x,435,67,48,0x355366)
  _TypeAt("+" & String($i*4),$x+22,438,8,0xB9CDD7)
  If $obj="0000" Then
   _TypeAt("+",$x+24,453,12,0xFFFFFF)
  ElseIf StringLeft($obj,2)="82" Then
   For $a=0 To 3
    For $b=0 To 5
     _Box($x+18+$b*5,455+$a*5,5,5,(Mod($a+$b,2)=0 ? 0xFFFFFF : 0x192A36))
    Next
   Next
  ElseIf $objectArt[Dec(StringLeft($obj,2))] Then
   _GDIPlus_GraphicsDrawImageRect($mapG,$objectArt[Dec(StringLeft($obj,2))],$x+8,452,51,29)
  Else
   _TypeAt($obj,$x+14,456,10,0xFFCA78,1)
  EndIf
 Next
 _TypeAt("Paysage " & GUICtrlRead($terrain) & "     " & StringUpper($works[$s]),794,494,9,0xA8C3D0)
EndFunc
Func _DrawBoard()
 _BoardName()
 GUICtrlSetState($backBtn,($histPos>0 ? $GUI_ENABLE : $GUI_DISABLE))
 GUICtrlSetState($redoBtn,($histPos<$histN ? $GUI_ENABLE : $GUI_DISABLE))
 If Not $onMap Then Return
 $mapPen=_GDIPlus_PenCreate(0xFF000000,1)
 _GDIPlus_PenSetStartCap($mapPen,2)
 _GDIPlus_PenSetEndCap($mapPen,2)
 $mapBrush=_GDIPlus_BrushCreateSolid()
 _GDIPlus_GraphicsSetSmoothingMode($mapG,4)
 _GDIPlus_GraphicsClear($mapG,0xFF142734)
 Local $advice=""
 If $count Then
  _LayoutMap()
  _MapLandArt()
  _Profile()
  _PlanTabs()
  If $modePlan Then
   _PaintPanel()
   $advice=_TargetPlan()
  Else
   _ToolPanel()
  EndIf
 Else
  _TypeAt("Ouvrez un fichier .vtc pour afficher son tracé",291,224,16,0xFFFFFF,1)
 EndIf
 _GDIPlus_BrushDispose($mapBrush)
 _GDIPlus_PenDispose($mapPen)
 _VPresent($board,$mapBmp)
 GUICtrlSetData($mapZoom,($zoomed ? "Vue entière" : "Zoom local"))
 GUICtrlSetData($mapPaint,($stamping ? "Fin de copie" : "Copier la pièce"))
 Local $notice=_MixedNote()
 GUICtrlSetData($mapNote,($notice<>"" ? "Export limité  ⓘ" : ($stamping ? "Copie active" : ($closeFit ? "Fermeture visuelle" : "Tracé brut"))))
 GUICtrlSetColor($mapNote,($notice<>"" ? 0x98451F : 0x354A58))
 GUICtrlSetTip($mapNote,$notice)
 If $advice<>"" Then
  If GUICtrlRead($mapHint)<>$advice Then GUICtrlSetData($mapHint,$advice)
  Return
 EndIf
 GUICtrlSetData($mapHint,($stamping ? "Cliquez sur les sections à remplacer. Les objets sont conservés. Appuyez sur Fin de copie pour arrêter." : "Choisissez une section sur la carte ou le profil, puis une pièce à droite. Le tableau donne accès aux valeurs et aux exports."))
EndFunc