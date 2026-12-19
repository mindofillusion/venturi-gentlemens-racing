#include-once
; The two painting modes edit VTC words and intervals directly. No screen
; coordinates or preview graphics are persisted in the project.
Global $stockShape[256],$stockWords[256],$stockReady=False,$isClosed=False
Global $iconHit[120][3],$iconCount=0
Global $modePlan=0,$toolPlan="",$startPlan=-1,$hoverPlan=-1,$slotPlan=0,$sidePlan=18,$messagePlan=""
Global $catalog[12],$catalogN=0,$focusPlan=-1,$workFirst=0,$lastHover=TimerInit(),$seineGrade=False
Global $tabsPlan[3]=["Tracé","Décors","Ouvrages"]
Global $kindsPlan[4]=["pont","tunnel","bois","retirer"],$titlesPlan[4]=["Pont","Tunnel","Bois","Retirer"]
Global $worksInk[4]=[0x76D8FC,0xCEBAF6,0x83DEA0,0xFFA587]

Func _PlanMode($mode,$tool="")
 $modePlan=$mode
 $toolPlan=$tool
 $startPlan=-1
 $hoverPlan=-1
 $messagePlan=""
 $stamping=False
 $workFirst=0
 If Not $mode Then $focusPlan=-1
EndFunc
Func _CatalogPlan($f)
 _PlanMode(0)
 $isClosed=IsArray(IniReadSection($f,"circuit_ferme"))
 $stockReady=False
 Local $orig=IniReadSection($f,"segments")
 If IsArray($orig) Then
  For $j=0 To 255
   $stockWords[$j]=""
   $stockShape[$j]=""
  Next
  For $j=1 To $orig[0][0]
   Local $idx=Number(StringTrimLeft($orig[$j][0],1))
   Local $v=StringSplit($orig[$j][1],",",2)
   If $idx>=0 And $idx<256 And UBound($v)=7 Then
    $stockWords[$idx]=$v[2]&$v[3]&$v[4]&$v[5]
    $stockShape[$idx]=$v[0]&","&$v[1]&","&$v[6]
   EndIf
  Next
  $stockReady=True
 EndIf
 $catalogN=0
 $sidePlan=18
 $slotPlan=0
 $seineGrade=IniRead($f,"profil_seine","descente","0")="1"
 Local $folder=@ScriptDir & "\..\apercus-objets\" & StringFormat("%02d",$artCourse)
 Local $keys=StringSplit(IniRead($folder&"\types.ini","types","codes",""),"|",2)
 For $key In $keys
  If StringRegExp($key,"^[a-fA-F0-9]{2}$") And $key<>"00" And $catalogN<11 Then
   $catalog[$catalogN]=StringUpper($key)
   $catalogN+=1
  EndIf
 Next
 $catalog[$catalogN]="retirer"
EndFunc
Func _WorkText()
 Local $lines=$structureRows
 If $oldTunnel Then $lines &= ($lines="" ? "" : @LF) & "tunnel|628|738|SAINT-CLOUD"
 If $oldForest Then $lines &= ($lines="" ? "" : @LF) & "bois|936|1013|"
 Return $lines
EndFunc
Func _WorkState()
 Return Int($oldTunnel) & Int($oldForest) & $structureRows
EndFunc
Func _RestoreWork($state)
 $oldTunnel=StringMid($state,1,1)="1"
 $oldForest=StringMid($state,2,1)="1"
 $structureRows=StringTrimLeft($state,2)
 GUICtrlSetState($tunnel,($oldTunnel ? $GUI_CHECKED : $GUI_UNCHECKED))
 GUICtrlSetState($forest,($oldForest ? $GUI_CHECKED : $GUI_UNCHECKED))
EndFunc
Func _WorkIndex($kind)
 For $j=0 To 2
  If $kind=$kindsPlan[$j] Then Return $j
 Next
 Return 3
EndFunc
Func _WorkColor($kind)
 Return $worksInk[_WorkIndex($kind)]
EndFunc
Func _WorkAt($pos)
 Local $a=StringSplit(_WorkText(),@LF,2),$near=-1,$dist=16
 For $j=0 To UBound($a)-1
  Local $p=StringSplit($a[$j],"|",2)
  If UBound($p)<3 Then ContinueLoop
  If $pos>=Number($p[1]) And $pos<=Number($p[2]) Then Return $j
  ; Only snap outside a range if that whole interval is sub-pixel in overview.
  If Number($p[2])-Number($p[1])>=4 Then ContinueLoop
  For $k=1 To 2
   If Int($pos/16)=Int(Number($p[$k])/16) And Abs($pos-Number($p[$k]))<$dist Then
    $dist=Abs($pos-Number($p[$k]))
    $near=$j
   EndIf
  Next
 Next
 Return $near
EndFunc
Func _BeforeWork($kind)
 If $kind="tunnel" Then Return 116
 Return ($kind="pont" ? 82 : 55)
EndFunc
Func _AfterWork($kind)
 If $kind="tunnel" Then Return 6
 Return ($kind="pont" ? 7 : 37)
EndFunc
; Same limits as ouvrages.read, including interpolation at the final lane node.
Func _CheckWork($kind,$a,$b,$rows,$skip=-1)
 If $a<0 Or $b<=$a Or $b>=$count*16 Then Return "Choisissez deux positions distinctes sur le tracé."
 Local $first=Int($a/16),$width=$lanes[$first],$lo=$a-_BeforeWork($kind),$hi=$b+_AfterWork($kind)
 If $kind="tunnel" And $width<2 Then Return "Un tunnel demande au moins deux voies."
 For $i=$first To Int(($b+15)/16)
  If $lanes[Mod($i,$count)]<>$width Then Return "La largeur change près du segment " & $i & ". Choisissez une portion de largeur constante."
 Next
 If $kind<>"pont" Then
  For $i=$first To Int($b/16)
   If $curve[$i]<>0 Or $slope[$i]<>0 Then Return "Le segment " & $i & " tourne ou présente une pente. Les tunnels et les bois demandent une portion droite et plate."
  Next
 EndIf
 If $seineGrade And $hi>=1017 And $lo<=1159 Then Return "Cette zone empiète sur la descente de la Seine (1017 à 1159), approche comprise."
 Local $aRows=StringSplit($rows,@LF,2)
 For $j=0 To UBound($aRows)-1
  If $j=$skip Or $aRows[$j]="" Then ContinueLoop
  Local $p=StringSplit($aRows[$j],"|",2)
  If UBound($p)<3 Then Return "Vérifiez la liste des ouvrages."
  If Number($p[2])+_AfterWork($p[0])>=$lo And Number($p[1])-_BeforeWork($p[0])<=$hi Then Return "Trop près de « " & $p[0] & " » (" & $p[1] & " – " & $p[2] & "). Laissez de la place pour les approches."
 Next
 Return ""
EndFunc
Func _CheckWorkList($rows)
 Local $a=StringSplit($rows,@LF,2)
 For $i=0 To UBound($a)-1
  If $a[$i]="" Then ContinueLoop
  Local $p=StringSplit($a[$i],"|",2)
  If UBound($p)<>4 And UBound($p)<>8 Then Return "Format de l’ouvrage incorrect."
  If _WorkIndex($p[0])>2 Or Not StringRegExp($p[1]&"|"&$p[2],"^\d+\|\d+$") Then Return "Type ou positions incorrects."
  If UBound($p)=8 Then
   If $p[4]="haubans" And Number($p[5])>Number($p[2])-Number($p[1]) Then Return "Il faut une position par pylône."
  EndIf
  Local $errorText=_CheckWork($p[0],Number($p[1]),Number($p[2]),$rows,$i)
  If $errorText<>"" Then Return $errorText
 Next
 Return ""
EndFunc
Func _PutWork($pos)
 Local $rows=_WorkText(),$start=$startPlan,$end=$pos,$new="",$old=_WorkState()
 If $toolPlan="retirer" Then
  Local $hit=_WorkAt($pos)
  If $hit<0 Then Return "Aucun ouvrage ici. Cliquez sur sa portion colorée ou son étiquette."
  Local $all=StringSplit($rows,@LF,2)
  For $j=0 To UBound($all)-1
   If $j<>$hit Then $new &= ($new="" ? "" : @LF) & $all[$j]
  Next
  $workFirst=0
 Else
  If $start<0 Then
   $startPlan=$pos
   Return ""
  EndIf
  If $pos<$start Then
   $end=$start
   $start=$pos
  EndIf
  Local $reason=_CheckWork($toolPlan,$start,$end,$rows)
  If $reason<>"" Then Return $reason
  $new=$rows & ($rows="" ? "" : @LF) & $toolPlan & "|" & $start & "|" & $end & "|"
  $workFirst=Int((UBound(StringSplit($new,@LF,2))-1)/5)*5
 EndIf
 _RestoreWork("00"&$new)
 _RecordChange(-1,$old,_WorkState())
 $startPlan=-1
 If $toolPlan="retirer" Then Return "Ouvrage retiré. Annuler permet de le restaurer."
 Return "Ajout de « " & $toolPlan & " » de " & $start & " à " & $end & ". Utilisez Détails pour personnaliser cet ouvrage."
EndFunc
Func _PieceAt($id)
 Return $hazard[Int($id/4)][Mod($id,4)]
EndFunc
Func _SetWord($id,$word)
 $hazard[Int($id/4)][Mod($id,4)]=$word
EndFunc
Func _RestoreGate($value)
 Local $v=StringSplit($value,",",2)
 _SetWord(Number($v[0]),$v[1])
 _SetWord(Number($v[2]),$v[3])
EndFunc
Func _PutObject($pos)
 Local $i=Int($pos/16),$id=Int($pos/4),$word=_PieceAt($id),$old=_CapturePiece($i)
 If $toolPlan="82" Then
  If StringLeft($word,2)="82" Then
   $startPlan=$id*4
   Return "Portique sélectionné. Cliquez sur une case libre pour le déplacer."
  EndIf
  If $startPlan<0 Then Return "Cliquez d’abord sur le drapeau du portique à déplacer."
  If $word<>"0000" Then Return "Cette case est occupée. Choisissez une case libre."
  Local $src=Int($startPlan/4),$gate=_PieceAt($src)
  If StringLeft($gate,2)<>"82" Then Return "Sélectionnez le portique à déplacer."
  _RecordChange(-2,$src&","&$gate&","&$id&","&$word,$src&",0000,"&$id&","&$gate)
  _SetWord($id,$gate)
  _SetWord($src,"0000")
  $startPlan=-1
  Return "Portique déplacé. Le nombre de portiques est conservé."
 EndIf
 If StringLeft($word,2)="82" Then Return "Portique protégé. Utilisez la vignette à damier pour le déplacer."
 Local $new=($toolPlan="retirer" ? "0000" : $toolPlan&Hex(BitAND($sidePlan,255),2))
 If $new=$word Then Return "Aucun changement à cette position."
 _SetWord($id,$new)
 _Remember($i,$old)
 Return ($new="0000" ? "Objet retiré" : "Objet "&$toolPlan&" posé") & " à la position " & $id*4 & "."
EndFunc
Func _PointOnMap($pos, ByRef $x, ByRef $y)
 Local $i=Int($pos/16),$f=Mod($pos,16)/16
 $x=$px[$i]+($px[$i+1]-$px[$i])*$f
 $y=$pyMap[$i]+($pyMap[$i+1]-$pyMap[$i])*$f
EndFunc
Func _HitPlan($x,$y)
 If $x>=16 And $x<752 And $y>=432 And $y<517 Then Return Int(($x-16)*$count*16/736)
 If $x<0 Or $x>=768 Or $y<38 Or $y>=418 Then Return -1
 If $modePlan=1 Then
  For $k=$iconCount-1 To 0 Step -1
   If Abs($x-$iconHit[$k][0])<15 And Abs($y-$iconHit[$k][1])<10 Then Return $iconHit[$k][2]
  Next
 EndIf
 Local $best=325,$hit=-1,$prev="",$dx,$dy,$t,$norm,$dd
 For $j=0 To $count-1
  $dx=$px[$j+1]-$px[$j]
  $dy=$pyMap[$j+1]-$pyMap[$j]
  If $modePlan=2 And ($toolPlan="" Or $toolPlan="retirer") And $works[$j]<>"" And $works[$j]<>$prev And Abs($x-$px[$j])<=25 And $y>=$pyMap[$j]-40 And $y<$pyMap[$j]-23 Then
   Local $rows=StringSplit(_WorkText(),@LF,2)
   For $row In $rows
    Local $part=StringSplit($row,"|",2)
    If UBound($part)>=3 And Int(Number($part[1])/16)=$j Then Return Number($part[1])
   Next
  EndIf
  If $modePlan=1 And Abs($px[$j]-$x)<60 And Abs($pyMap[$j]-$y)<65 Then
   For $flag=0 To 3
    If StringLeft($hazard[$j][$flag],2)<>"82" Then ContinueLoop
    Local $fx=$px[$j]+$dx*$flag/4,$fy=$pyMap[$j]+$dy*$flag/4
    If $x>=$fx-1 And $x<=$fx+16 And $y>=$fy-24 And $y<=$fy-10 Then Return $j*16+4*$flag
   Next
  EndIf
  $prev=$works[$j]
  $norm=$dx*$dx+$dy*$dy
  If $norm<0.00001 Then ContinueLoop
  $t=(($x-$px[$j])*$dx+($y-$pyMap[$j])*$dy)/$norm
  If $t<0 Then $t=0
  If $t>1 Then $t=1
  $dd=($x-$px[$j]-$t*$dx)^2+($y-$pyMap[$j]-$t*$dy)^2
  If $dd<$best Then
   $best=$dd
   $hit=$j*16+Int(16*$t)
  EndIf
 Next
 Return MinimumPosition($hit)
EndFunc
Func _SnapPlan($x,$y)
 Local $p=_HitPlan($x,$y)
 If $modePlan=1 And $p>=0 Then $p=4*Int($p/4)
 Return $p
EndFunc
Func _PlanHover()
 If Not $onMap Or Not $count Or $modePlan=0 Or TimerDiff($lastHover)<40 Then Return
 $lastHover=TimerInit()
 Local $pt=GUIGetCursorInfo($gui),$new=-1
 If IsArray($pt) And $pt[4]=$board Then $new=_SnapPlan($pt[0]-12,$pt[1]-50)
 If $new=$hoverPlan Then Return
 $hoverPlan=$new
 $messagePlan=""
 _DrawBoard()
EndFunc
Func _PlanClick($pos)
 If $pos<0 Or $pos>=$count*16 Then Return
 $selected=Int($pos/16)
 $slotPlan=Int(Mod($pos,16)/4)
 $messagePlan=""
 If $toolPlan<>"" Then
  If $modePlan=1 Then
   $messagePlan=_PutObject($pos)
  Else
   $messagePlan=_PutWork($pos)
  EndIf
 EndIf
 _Fields()
 _DrawBoard()
EndFunc
Func _PanelClick($x,$y)
 If $x<794 Or $x>=1082 Then Return
 Local $j,$a,$r
 If $y>=474 And $y<510 Then
  _PlanMode($modePlan)
 ElseIf $modePlan=1 Then
  If $y>=56 And $y<260 Then
   $j=Int(($x-794)/72)+4*Int(($y-56)/68)
   If $j>$catalogN Or Mod($x-794,72)>=67 Or Mod($y-56,68)>=63 Then Return
   _PlanMode(1,$catalog[$j])
  ElseIf $y>=292 And $y<324 And $toolPlan<>"82" And $toolPlan<>"retirer" Then
   Switch $x
    Case 794 To 830
     If $sidePlan>-128 Then $sidePlan-=1
    Case 834 To 899
     $sidePlan=-18
    Case 903 To 971
     $sidePlan=0
    Case 975 To 1040
     $sidePlan=18
    Case 1044 To 1081
     If $sidePlan<127 Then $sidePlan+=1
   EndSwitch
  ElseIf $y>=371 And $y<431 And Mod($x-794,72)<67 Then
   _PlanClick($selected*16+4*Int(($x-794)/72))
   Return
  EndIf
 Else
  If $y>=58 And $y<192 Then
   If Mod($x-794,144)>=139 Or Mod($y-58,67)>=62 Then Return
   $j=Int(($x-794)/144)+2*Int(($y-58)/67)
   _PlanMode(2,$kindsPlan[$j])
  ElseIf $y>=255 And $y<285 Then
   $a=StringSplit(_WorkText(),@LF,2)
   If $x>=1014 And $x<1046 And $workFirst>0 Then $workFirst-=5
   If $x>=1049 And $workFirst+5<UBound($a) Then $workFirst+=5
  ElseIf $y>=290 And $y<460 And _WorkText()<>"" Then
   $a=StringSplit(_WorkText(),@LF,2)
   $j=$workFirst+Int(($y-290)/34)
   If $j>=UBound($a) Then Return
   $r=StringSplit($a[$j],"|",2)
   If UBound($r)<3 Then Return
   $startPlan=-1
   $toolPlan=""
   $focusPlan=Int(Number($r[1])/16)
   _PlanClick(Number($r[1]))
   Return
  EndIf
 EndIf
 $messagePlan=""
 _DrawBoard()
EndFunc
Func _TabPlan($x,$y)
 If $x<10 Or $x>=358 Or $y<3 Or $y>=35 Then Return
 Local $mode=Int(($x-10)/116)
 If $mode And $modePlan=0 Then $focusPlan=$selected
 _PlanMode($mode)
 _DrawBoard()
EndFunc
Func _PlanChip($x,$y,$w,$h,$label,$on=False)
 _Box($x,$y,$w,$h,($on ? 0xFFCE55 : 0x355366))
 _TypeAt($label,$x+($w-6.6*StringLen($label))/2-2,$y+($h-19)/2,10,($on ? 0x142734 : 0xF5FAFC),1)
EndFunc
Func _PlanTabs()
 For $j=0 To 2
  _PlanChip(10+$j*116,4,110,30,$tabsPlan[$j],$j=$modePlan)
 Next
 If $modePlan=0 Then
  _Dot(388,19,4,0xFFAC66)
  _TypeAt("Objet",396,9)
  _TypeAt("Vue schématique   /   " & ($zoomed ? "détail" : "ensemble"),559,9,9,0xADCAD9)
 Else
  Local $p=($hoverPlan>=0 ? $hoverPlan : $selected*16+$slotPlan*4)
  _TypeAt("Segment  "&StringFormat("%03d",Int($p/16))&"     /     Position  "&$p,377,9,10,0xF4FCFF,1)
  _TypeAt(($zoomed ? "Zoom local" : "Vue entière"),664,10,9,0xA8C3D0)
 EndIf
EndFunc
Func _IconPlan($type,$x,$y,$big=False)
 Local $img=$objectArt[Dec($type)]
 If $type="82" Then
  For $i=0 To 3
   For $j=0 To 5
    _Box($x-18+$j*6,$y-12+$i*6,6,6,(Mod($i+$j,2)=0 ? 0xFFFFFF : 0x142734))
   Next
  Next
 ElseIf $type="retirer" Then
  _Stroke($x-9,$y-9,$x+9,$y+9,0xFFA587,3)
  _Stroke($x-9,$y+9,$x+9,$y-9,0xFFA587,3)
 ElseIf $img Then
  If $big Then
   _GDIPlus_GraphicsDrawImageRectRect($mapG,$img,61,37,158,96,$x-30,$y-18,60,36)
  Else
   _GDIPlus_GraphicsDrawImageRect($mapG,$img,$x-26,$y-16,52,32)
  EndIf
 Else
  _TypeAt($type,$x-10,$y-10,10)
 EndIf
EndFunc
Func _DecorsPanel()
 Local $x,$y,$on,$j,$p=$selected*16+$slotPlan*4
 _TypeAt("Décors",794,9,14,0xFFCE55,1)
 _TypeAt("Choisissez une vignette puis cliquez sur la route.",794,34,8,0xC6DCE5)
 For $j=0 To $catalogN
  $x=794+72*Mod($j,4)
  $y=56+68*Int($j/4)
  $on=$toolPlan=$catalog[$j]
  _Box($x,$y,67,63,($on ? 0xFFCE55 : 0x355366))
  _Box($x+3,$y+3,61,38,0x303030)
  _IconPlan($catalog[$j],$x+33,$y+22,True)
  Local $title=$catalog[$j]
  If $title="retirer" Then $title="Retirer"
  If $title="82" Then $title="Portique"
  If $title="A2" Then $title="Huile"
  If $title="A3" Then $title="Eau"
  _TypeAt($title,$x+32-3*StringLen($title),$y+42,9,($on ? 0x142734 : 0xE2ECF1),1)
 Next
 If $toolPlan="82" Or $toolPlan="retirer" Then
  _TypeAt(($toolPlan="82" ? "Déplacer un portique" : "Effacer un objet"),794,273,11,0xFFCE55,1)
  _TypeAt(($toolPlan="82" ? "Drapeau de départ, puis case libre." : "Les ouvrages restent en place."),794,299,9,0xBCCFDA)
 Else
  _TypeAt("DÉCALAGE LATÉRAL",794,269,9,0xBCCFDA,1)
  _TypeAt(StringFormat("%+d",$sidePlan),1032,267,11,0xFFCE55,1)
  _PlanChip(794,292,36,32,"−")
  _PlanChip(834,292,65,32,"Gauche",$sidePlan<0)
  _PlanChip(903,292,68,32,"Centre",$sidePlan=0)
  _PlanChip(975,292,65,32,"Droite",$sidePlan>0)
  _PlanChip(1044,292,36,32,"+")
 EndIf
 _TypeAt("SEGMENT  "&StringFormat("%03d",$selected)&"    /    4 emplacements",794,343,9,0xBBD8E0,1)
 For $j=0 To 3
  $x=794+72*$j
  Local $obj=StringLeft($hazard[$selected][$j],2)
  _Box($x,371,67,60,($j=$slotPlan ? 0xFFCE55 : 0x355366))
  _Box($x+2,373,63,35,0x203443)
  If $obj="00" Then
   _TypeAt("+",$x+26,377,13,0x8AB1C1)
  Else
   _IconPlan($obj,$x+33,391)
  EndIf
  _TypeAt("+"&$j*4,$x+22,410,9,($j=$slotPlan ? 0x142734 : 0xDCE8E8),1)
 Next
 If $hoverPlan>=0 Then $p=$hoverPlan
 Local $value=_PieceAt(Int($p/4)),$lat=Dec(StringRight($value,2))
 If $lat>127 Then $lat-=256
 _TypeAt("Position "&$p&"    /    "&($value="0000" ? "libre" : "objet "&StringLeft($value,2)&"    ·    décalage "&$lat),794,441,9,0xDCE8E8)
EndFunc
Func _WorksPanel()
 _TypeAt("Ouvrages",794,9,14,0xFFCE55,1)
 _TypeAt("Cliquez sur les deux extrémités de la portion.",794,34,8,0xC6DCE5)
 Local $i,$x,$y,$ink,$on
 For $i=0 To 3
  $x=794+144*Mod($i,2)
  $y=58+67*Int($i/2)
  $on=$toolPlan=$kindsPlan[$i]
  _Box($x,$y,139,62,($on ? 0xFFCE55 : 0x355366))
  _Box($x+4,$y+5,49,52,0x142734)
  $ink=$worksInk[$i]
  Switch $i
   Case 0
    For $j=0 To 1
     Local $cx=$x+18+$j*20
     _Stroke($cx,$y+15,$cx,$y+44,$ink,2)
     _Stroke($cx-9,$y+34,$cx,$y+17,0xD5F9FF)
     _Stroke($cx+9,$y+34,$cx,$y+17,0xD5F9FF)
    Next
    _Stroke($x+8,$y+34,$x+48,$y+34,$ink,3)
   Case 1
    _Dot($x+28,$y+32,17,$ink)
    _Box($x+11,$y+32,34,12,$ink)
    _Dot($x+28,$y+32,11,0x142734)
    _Box($x+17,$y+32,22,18,0x142734)
    _Stroke($x+28,$y+40,$x+28,$y+45,0xFFFFFF,2)
   Case 2
    _Pine($x+18,$y+40)
    _Pine($x+29,$y+30)
    _Pine($x+39,$y+40)
   Case 3
    _IconPlan("retirer",$x+28,$y+31)
  EndSwitch
  _TypeAt($titlesPlan[$i],$x+62,$y+20,10,($on ? 0x142734 : 0xFFFFFF),1)
 Next
 Local $note="Choisissez un outil ou un ouvrage existant."
 If $toolPlan<>"" Then $note="Choisissez le premier point sur le plan."
 If $startPlan>=0 Then $note="Position "&$startPlan&"   →   "&($hoverPlan>=0 ? $hoverPlan : "choisissez l’autre extrémité")
 If $toolPlan="retirer" Then $note="Cliquez sur l’ouvrage à retirer du plan."
 _TypeAt($note,794,207,9,0xFFDB81,1)
 _TypeAt("Les réglages fins sont dans Détails.",794,229,9,0xBBD8E0)
 Local $rows=StringSplit(_WorkText(),@LF,2),$n=(_WorkText()="" ? 0 : UBound($rows))
 If $workFirst>=$n Then $workFirst=0
 _TypeAt("SUR LE CIRCUIT    /    "&$n,794,261,9,0xBDD7DF,1)
 If $n>5 Then
  _PlanChip(1014,255,31,30,"‹")
  _PlanChip(1049,255,31,30,"›")
 EndIf
 If $n=0 Then _TypeAt("Aucun ouvrage",795,302,10,0xBBD8E0)
 For $i=$workFirst To $n-1
  If $i-$workFirst>=5 Then ExitLoop
  Local $p=StringSplit($rows[$i],"|",2)
  If UBound($p)<4 Then ContinueLoop
  $y=290+($i-$workFirst)*34
  $ink=_WorkColor($p[0])
  Local $current=($selected*16+15>=Number($p[1]) And $selected*16<=Number($p[2]))
  _Box(794,$y,286,30,($current ? 0x496475 : 0x2A4454))
  _Box(794,$y,4,30,$ink)
  _TypeAt(StringUpper($p[0]),804,$y+6,8,$ink,1)
  _TypeAt($p[1]&" – "&$p[2],869,$y+5,9)
  _TypeAt(StringLeft($p[3],12),972,$y+6,8,0xD4E1EA)
 Next
EndFunc
Func _PaintPanel()
 _Box(780,0,316,522,0x203443)
 If $modePlan=1 Then
  _DecorsPanel()
 Else
  _WorksPanel()
 EndIf
 _PlanChip(794,474,286,36,($toolPlan="" ? "Sélection active" : "Fin de pose   ·   Échap"))
EndFunc
Func _HighlightRange($a,$b,$col)
 Local $x,$y,$u,$v,$stop
 _PointOnMap($a,$x,$y)
 While $a<$b
  $stop=(Int($a/16)+1)*16
  If $stop>$b Then $stop=$b
  _PointOnMap($stop,$u,$v)
  _Stroke($x,$y,$u,$v,0x142734,9)
  _Stroke($x,$y,$u,$v,$col,6)
  $x=$u
  $y=$v
  $a=$stop
 WEnd
EndFunc
Func _TargetPlan()
 Local $color=0xFFCE55,$x,$y,$a=$startPlan,$b=$hoverPlan,$hint=""
 If $modePlan=1 Then
  $hint="Choisissez une vignette. Zoom local affiche les objets de chaque côté de la route. Cliquez sur une case pour viser une position précise."
  If $toolPlan<>"" Then $hint="Cliquez sur la route ou une case à droite pour remplacer son contenu. Échap ou clic droit termine la pose."
  If $toolPlan="82" Then $hint="Cliquez sur le portique puis sur son nouvel emplacement. Échap annule la sélection."
 Else
  $hint="Choisissez un ouvrage, puis cliquez sur ses deux extrémités. Le profil sous la carte permet aussi de les placer."
  If $toolPlan="retirer" Then $hint="Cliquez sur la portion colorée à retirer. Les objets et le tracé sont conservés."
  If $a>=0 Then $hint="Premier point en "&$a&". Choisissez le second point. Clic droit ou Échap pour abandonner."
 EndIf
 _GDIPlus_GraphicsSetClipRect($mapG,0,38,768,380)
 If $modePlan=2 And $b>=0 Then
  If $a>=0 Then
   Local $lo=($a<$b ? $a : $b),$hi=($a<$b ? $b : $a)
   Local $why=_CheckWork($toolPlan,$lo,$hi,_WorkText())
   If $why<>"" Then
    $hint=$why
    $color=0xFF684F
   Else
    $color=0x9EFFBD
    $hint="Portion disponible de "&$lo&" à "&$hi&". Cliquez pour poser l’ouvrage."
   EndIf
   _HighlightRange($lo,$hi,$color)
  ElseIf $toolPlan="retirer" Or $toolPlan="" Then
   Local $idx=_WorkAt($b)
   If $idx>=0 Then
    Local $rows=StringSplit(_WorkText(),@LF,2),$p=StringSplit($rows[$idx],"|",2)
    If $toolPlan="retirer" Then $color=0xFF785A
    If Number($p[1])>=0 And Number($p[2])<$count*16 Then _HighlightRange(Number($p[1]),Number($p[2]),$color)
   EndIf
  EndIf
 EndIf
 If $a>=0 Then
  _PointOnMap($a,$x,$y)
  _Dot($x,$y,7,0x142734)
  _Dot($x,$y,4,0xFFFFFF)
 EndIf
 If $b>=0 Then
  _PointOnMap($b,$x,$y)
  If $modePlan=1 And $toolPlan="retirer" Then $color=0xFF785A
  _Dot($x,$y,6,0x142734)
  _Dot($x,$y,4,$color)
  If $modePlan=1 And $toolPlan<>"" Then
   Local $sy=($y<93 ? $y+34 : $y-34)
   _Stroke($x,$y,$x,$sy,$color,2)
   _Box($x-30,$sy-18,60,36,0x303030)
   _IconPlan($toolPlan,$x,$sy,True)
  EndIf
 EndIf
 _GDIPlus_GraphicsResetClip($mapG)
 If $a>=0 Then _Stroke(16+736*$a/($count*16),448,16+736*$a/($count*16),497,0xFFFFFF,2)
 If $b>=0 Then _Stroke(16+736*$b/($count*16),448,16+736*$b/($count*16),497,$color,2)
 If $messagePlan<>"" Then Return $messagePlan
 Return $hint
EndFunc
; In detail view keep thumbnails on the correct side of the directed route.
; A collision between two captions hides only the caption, never the object.
Func _MapIcons()
 $iconCount=0
 Local $x,$y,$u,$v,$id,$i,$j,$word,$type,$offset,$dx,$dy,$length,$side,$dist,$visible
 For $id=0 To $count*4-1
  $i=Int($id/4)
  If Not $zoomed And $i<>$selected Then ContinueLoop
  $word=_PieceAt($id)
  $type=StringLeft($word,2)
  If $type="00" Or $type="82" Or Not $objectArt[Dec($type)] Then ContinueLoop
  _PointOnMap(4*$id,$x,$y)
  If $x<0 Or $y<38 Or $x>768 Or $y>418 Then ContinueLoop
  $dx=$px[$i+1]-$px[$i]
  $dy=$pyMap[$i+1]-$pyMap[$i]
  $length=Sqrt($dx*$dx+$dy*$dy)
  If $length<0.01 Then ContinueLoop
  $offset=Dec(StringRight($word,2))
  $side=($offset>127 ? -1 : 1)
  For $dist=29 To 85 Step 27
   $u=$x-$side*$dy*$dist/$length
   $v=$y+$side*$dx*$dist/$length
   If $u<17 Or $u>750 Or $v<50 Or $v>406 Then ExitLoop
   $visible=True
   For $j=0 To $iconCount-1
    If Abs($u-$iconHit[$j][0])<33 And Abs($v-$iconHit[$j][1])<22 Then
     $visible=False
     ExitLoop
    EndIf
   Next
   If Not $visible Then ContinueLoop
   $iconHit[$iconCount][0]=$u
   $iconHit[$iconCount][1]=$v
   $iconHit[$iconCount][2]=$id*4
   $iconCount+=1
   _Stroke($x,$y,$u,$v,0x182F35,1.5)
   _Box($u-16,$v-11,32,22,($i=$selected ? 0xFFCE55 : 0xBDD2DF))
   _GDIPlus_GraphicsDrawImageRectRect($mapG,$objectArt[Dec($type)],61,37,158,96,$u-15,$v-10,30,20)
   If $iconCount=120 Then Return
   ExitLoop
  Next
 Next
EndFunc
Func _ChangedObjects()
 If Not $stockReady Or $isClosed Then Return False
 For $i=0 To $count-1
  If $stockWords[$i]<>($hazard[$i][0]&$hazard[$i][1]&$hazard[$i][2]&$hazard[$i][3]) Then Return True
 Next
 Return False
EndFunc
Func _MixedNote()
 If Not $stockReady And Not $isClosed Then Return ""
 Local $rows=StringSplit(_WorkText(),@LF,2)
 For $i=0 To $count-1
  If $isClosed And $lanes[$i]<>4 Then Return "Circuit fermé — conserver quatre voies."
  If Not $isClosed And $stockShape[$i]<>($curve[$i]&","&$slope[$i]&","&$flags[$i]) Then Return "Segment "&$i&" modifié. Pour exporter la ROM avec les décors, conserver les courbes et pentes d’origine."
  If Not $isClosed And $stockWords[$i]=($hazard[$i][0]&$hazard[$i][1]&$hazard[$i][2]&$hazard[$i][3]) Then ContinueLoop
  For $j=0 To 3
   Local $old=StringMid($stockWords[$i],4*$j+1,4),$val=$hazard[$i][$j],$at=16*$i+4*$j
   If Not $isClosed And $old=$val Then ContinueLoop
   If $isClosed And $at=0 And $val="8200" Then ContinueLoop
   If ($isClosed And $at=0) Or (Not $isClosed And StringLeft($old,2)="82") Or StringLeft($val,2)="82" Then Return "Position "&$at&" — le portique est intégré à la chaussée. Garder son emplacement d’origine pour l’export ROM."
   If $val="0000" Then ContinueLoop
   For $row In $rows
    Local $p=StringSplit($row,"|",2)
    If UBound($p)<3 Then ContinueLoop
    If ($p[0]="pont" Or $p[0]="tunnel") And $at>=Number($p[1]) And $at<=Number($p[2]) Then Return "Position "&$at&" — déplacer le décor hors du "&$p[0]&" pour l’export ROM."
   Next
  Next
 Next
 Return ""
EndFunc
