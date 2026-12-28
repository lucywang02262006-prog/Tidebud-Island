shader_type canvas_item;

// Only crop stamps carry the marker. Preserve Godot's own font and UI sampling.
uniform bool sharpen = false;
varying flat int bits;
varying flat int sheet;
varying vec4 tint;

void vertex(){
	tint=COLOR;
	ivec4 code=ivec4(round(COLOR*255.0));
	bool stamp=code.b>=251 && code.b<=253 && code.a==127;
	bits=stamp ? code.r+(code.g<<8) : 0;
	sheet=stamp ? 253-code.b : 0;
}

float glint(float x,float width){
	return 1.0-smoothstep(0.0,width,abs(x));
}

float hash21(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}

// Irregular triangular cut. Return facet index, seam and broad face lighting.
vec3 facet(vec2 uv){
	vec2 v=mat2(vec2(1.,.31),vec2(-.42,.96))*uv*6.0;
	vec2 cell=floor(v);
	vec2 f=fract(v);
	bool flip=hash21(cell)>.5;
	if(flip){ f.x=1.-f.x; }
	float side=step(1.,f.x+f.y);
	float edge=min(abs(f.x+f.y-1.),min(min(f.x,1.-f.x),min(f.y,1.-f.y)));
	float id=hash21(cell+side*13.41);
	return vec3(id,1.-smoothstep(.0,.045,edge),.25*f.x+.30*f.y);
}

vec3 metal(float shine){
	vec3 c=mix(vec3(.25,.092,.015),vec3(.79,.385,.035),smoothstep(.04,.4,shine));
	c=mix(c,vec3(1.,.79,.17),smoothstep(.32,.65,shine));
	return mix(c,vec3(1.,1.,.88),smoothstep(.65,.98,shine));
}

void fragment(){
	if(bits==0){
		if(sharpen){ COLOR=texture(TEXTURE,UV,-.55)*tint; }
	}else{
		vec2 uv=sheet==0 ? UV : UV*2.-vec2(float(sheet-1),0.);
		vec4 src=texture(TEXTURE,UV,-.45);
		vec3 base=src.rgb;
		float lum=dot(base,vec3(.27,.61,.12));
		float tick=TIME*1.4;
		vec2 p=uv-.5;
		float band=uv.x*.62+uv.y*.81+.16*lum;
		float sweep=glint(band-.73-.44*sin(tick*.68),.064);
		float alpha=src.a;
		vec3 c=base;
		bool gold=(bits&2)!=0;
		bool gem=(bits&4)!=0;
		if(gold || gem){
			float lens=length(p*vec2(1.25,1.));
			float env=uv.y+.32*p.x+.58*lens*lens+.28*(lum-.5)+.04*sin(tick);
			float shine=.38+.17*sin(env*15.)+.075*sin(env*34.+.2)+.87*(lum-.42);
			shine+=.34*glint(fract(env*2.55)-.21,.047)+.27*sweep;
			vec3 bullion=metal(shine)*.79+vec3(.32,.27,.19)*lum;
			bullion+=vec3(.23,.21,.16)*smoothstep(.88,.99,hash21(floor(uv*74.)));
			c=bullion;
			if(gem){
				vec3 cut=facet(uv);
				float light=clamp(.39*cut.x+.77*lum+.19*cut.z-.17*uv.y,0.,1.);
				vec3 glass=mix(vec3(.085,.23,.37),vec3(.40,.78,.87),smoothstep(.1,.61,light));
				glass=mix(glass,vec3(.95,1.,1.),smoothstep(.54,.86,light));
				glass+=vec3(.46,.47,.42)*(cut.y*.39+sweep*.85+glint(cut.x,.09));
				glass=mix(glass,base*.32+vec3(.32,.56,.65)*lum,.22);
				float ore=gold ? smoothstep(.49,.53,cut.x)+cut.y : 0.;
				c=mix(glass,bullion,clamp(ore,0.,1.));
				alpha*=mix(.66+.29*light,1.,max(cut.y,min(1.,ore)));
			}
		}
		if(!gold && !gem){
			vec3 shade=vec3(0.);
			float count=0.;
			if((bits&8)!=0){ shade+=vec3(.02,.97,.51); count++; }
			if((bits&16)!=0){ shade+=vec3(.56,.21,.96); count++; }
			if((bits&32)!=0){ shade+=vec3(1.,.22,.02); count++; }
			if((bits&64)!=0){ shade+=vec3(.19,.75,.55); count++; }
			if((bits&128)!=0){ shade+=vec3(.84,.84,1.); count++; }
			if((bits&256)!=0){ shade+=vec3(.20,.19,.51); count++; }
			if((bits&512)!=0){ shade+=vec3(.16,.64,.98); count++; }
			if((bits&1024)!=0){shade+=vec3(.63,.86,1.);count++;}
			if((bits&16384)!=0){shade+=vec3(.98,.57,.62);count++;}
			if((bits&32768)!=0){shade+=vec3(.09,.50,.38);count++;}
			if(count>0.){
				vec3 hue=shade/count;
				vec3 paint=mix(hue*.18,hue,smoothstep(.08,.70,lum));
				paint=mix(paint,vec3(1.),smoothstep(.62,1.,lum)*.82);
				c=mix(base,paint,.75);
			}
		}
		bool layered=(bits&1023)!=0;
		if((bits&12288)!=0){
			float spec=.22*sin(uv.y*14.+p.x*4.+lum*7.+.28*sin(tick))+.88*lum+.36*sweep;
			vec3 silver=mix(vec3(.19,.22,.29),vec3(.97,.97,1.),smoothstep(.06,.78,spec));
			vec3 bronze=mix(vec3(.23,.13,.085),vec3(1.,.76,.42),smoothstep(.05,.84,spec));
			bronze=mix(bronze,vec3(.18,.43,.36),smoothstep(.69,.92,hash21(floor(uv*19.)))*.7);
			float bronze_part=(bits&8192)==0 ? 0. : ((bits&4096)==0 ? 1. : smoothstep(.42,.57,uv.y));
			c=mix(c,mix(silver,bronze,bronze_part),layered ? .75*smoothstep(.48,.76,uv.x+.25*sin(uv.y*6.)) : .96);
			c+=.14*sweep;
		}
		if((bits&2048)!=0){
			vec3 rainbow=.66+.32*cos(vec3(0.,4.19,2.09)+uv.y*5.+uv.x*3.+tick*.58);
			c=mix(c,rainbow*(.28+1.26*lum),layered ? .48 : .89);
		}
		if((bits&32768)!=0){
			float vein=glint(sin(p.y*12.+sin(uv.x*7.)+lum*3.),.12);
			c=mix(c,vec3(.035,.31,.22)*(.42+lum)+vec3(.36,.66,.48)*vein,.76*(1.-smoothstep(.25,.78,uv.x)));
			c+=.26*sweep;
		}
		if((bits&16384)!=0){ c=mix(c,vec3(.99,.63,.67)*(.43+lum),.83*(1.-smoothstep(.18,.54,uv.y))); }
		if((bits&1024)!=0){ c=mix(c,vec3(.79,.94,1.),.63*smoothstep(.4,.98,uv.y+hash21(floor(uv*64.))*.26)); }
		if((bits&8)!=0){
			float veins=glint(fract(uv.y*3.1+sin(uv.x*9.)*.22+.37*lum-tick*.13)-.5,.1);
			c+=vec3(.05,1.,.48)*(.48*veins+.14+.08*sin(tick*2.));
		}
		if((bits&16)!=0){
			float path=.42+.13*sin(uv.y*11.)+.06*sin(uv.y*34.+.12*sin(7.*tick));
			c+=vec3(.69,.45,1.)*glint(uv.x-path,.046);
		}
		if((bits&32)!=0){
			float heat=smoothstep(.45,.91,uv.y+.065*sin(uv.x*21.+tick*3.));
			c=mix(c,vec3(1.,.16+.62*heat,.025),heat*.87);
		}
		if((bits&64)!=0){ c+=vec3(.19,.39,.22)*glint(uv.y+.16*sin(5.*uv.x+tick)-.36,.044); }
		if((bits&128)!=0){ c+=vec3(.47,.5,.66)*(.8*sweep+.29*(1.-uv.x)); }
		if((bits&256)!=0){
			float dust=hash21(floor(uv*28.));
			if(dust>.953){c=mix(c,vec3(1.,.87,.42),.79+.2*sin(19.*dust+tick*2.));}
		}
		if((bits&512)!=0){ c+=vec3(.22,.42,.49)*glint(uv.y+.18*uv.x-.74,.06); }
		c=mix(c,vec3(dot(c,vec3(.3,.59,.11))),.14);
		COLOR=vec4(c*(.86+.23*lum),alpha);
	}
}
