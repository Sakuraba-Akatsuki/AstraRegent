vec3 lustre(vec3 p,vec3 n,vec3 ink,float s,float kind,float flex,float clock){
 vec3 eye=vec3(0.,0.,1.);
 vec3 key=normalize(vec3(-.524,.861,.411));
 float flank=smoothstep(.006,.192,s);
 float shade=dot(n,key)*.45+.55;
 float crest=clamp(1.-abs(n.z),0.,1.);
 float rim=crest*crest;
 float spec=pow(max(.0,dot(n,normalize(key+eye))),16.);
 float goldLight=max(0.,dot(n,normalize(vec3(.65,.52,-.74))));
 float fore=1.-smoothstep(.05,.36,s);
 float breath=.54+.46*cos(s*32.-clock*.63+.44);
 float back=.028+.97*max(.0,n.y*.59-n.x*.16+.36);
 vec3 environmental=vec3(.071,.148,.268)*(.32+.78*max(.0,-n.y));
 vec3 color=ink*(.24+.752*shade)+environmental;
 color+=vec3(.61,.72,.926)*rim*.58+vec3(.867,.723,.591)*goldLight*.49;
 color+=vec3(.69,.738,.83)*spec*.5;
 if(abs(kind-1.)<.4||kind>5.5){
    float silk=.48+.52*cos(p.x*.042+p.y*.025+p.z*.052-clock*.91);
    color=ink*(.42+.38*shade+.31*silk)+vec3(.39,.41,.51)*rim*.39;
    color+=vec3(.5,.394,.31)*goldLight*.53+vec3(.32,.24,.18)*spec;
    color*=1.-.48*flex;
 }
 if(abs(kind-2.)<.4){
    color=ink*(.41+.608*shade)+vec3(.33,.206,.131)*rim+vec3(.49,.372,.215)*spec;
 }
 if(abs(kind-3.)<.4||kind>6.5)color=ink*(1.23+.30*breath);
 if(abs(kind-4.)<.4){
    color=ink*(.16+.54*shade)+vec3(.19,.32,.43)*rim;
    color+=vec3(.25,.228,.216)*spec+vec3(.369,.286,.205)*goldLight*.68;
 }
 if(abs(kind-7.)<.35)color=vec3(.95,.713,.42)*(.75+.16*breath);
 float activeDepth=.76+.24*smoothstep(-120.,33.,p.z);
 float absorb=mix(.875,.31+.12*breath,flank);
 float last=1.-.525*smoothstep(.45,.998,s);
 if(abs(kind-1.)<.35){absorb=mix(absorb,.48+.27*breath,flank);last=.88-.438*smoothstep(.80,.97,s);}
 if(kind>6.5){absorb=.74;last=.745;}
 float strength=activeDepth*absorb*last;
 return color*strength;
}
