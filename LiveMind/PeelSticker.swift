import SwiftUI
import WebKit
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

private let RUNTIME = ##"""
"use strict";(()=>{var Lt=[{value:"white",label:"White"},{value:"sparkle",label:"Sparkle"},{value:"prism",label:"Prism"},{value:"ripple",label:"Ripple"},{value:"halftone",label:"Halftone"}],me=[{key:"image",label:"Picture",type:"select",default:"",options:[{value:"",label:"none"}]},{key:"shine",label:"Shine",type:"select",default:"white",options:Lt.map(o=>({value:o.value,label:o.label}))},{key:"shineStrength",label:"Strength",type:"float",default:1,min:0,max:2,step:.01},{key:"shineSize",label:"Size",type:"float",default:1,min:.4,max:2.5,step:.01},{key:"shineFade",label:"Fade",type:"float",default:.45,min:.1,max:2,step:.01,unit:"s"},{key:"fit",label:"Size",type:"float",default:.8,min:.4,max:.95,step:.01},{key:"border",label:"Border width",type:"float",default:.042,min:0,max:.1,step:.001},{key:"borderColor",label:"Border colour",type:"color",default:"#ffffff"},{key:"smooth",label:"Rounding",type:"float",default:.9,min:0,max:3,step:.05},{key:"curl",label:"Curl radius",type:"float",default:.085,min:.03,max:.2,step:.001},{key:"peelStart",label:"Lift width",type:"float",default:.22,min:.05,max:.8,step:.01},{key:"peelWidth",label:"Peel width",type:"float",default:1.8,min:.4,max:4,step:.05},{key:"maxAngle",label:"Max angle",type:"float",default:55,min:0,max:85,step:1,unit:"\xB0"},{key:"maxPull",label:"Max pull",type:"float",default:1.7,min:.3,max:2.5,step:.05},{key:"grabZone",label:"Grab zone",type:"float",default:.17,min:.05,max:.4,step:.01},{key:"grip",label:"Follow",type:"float",default:1800,min:200,max:4e3,step:10},{key:"returnSpeed",label:"Return speed",type:"float",default:140,min:30,max:800,step:5},{key:"movable",label:"Drag to move",type:"toggle",default:!1},{key:"tilt",label:"Tilt",type:"float",default:8,min:0,max:20,step:.5,unit:"\xB0"},{key:"moveLift",label:"Lift when moved",type:"float",default:.12,min:0,max:.4,step:.005},{key:"dropIn",label:"Drop in",type:"toggle",default:!0},{key:"backText",label:"Text",type:"select",default:"MetalForge",options:[{value:"MetalForge",label:"MetalForge"}]},{key:"backInk",label:"Text colour",type:"color",default:"#d6d6dc"},{key:"backPaper",label:"Paper colour",type:"color",default:"#f1f1f3"},{key:"shadow",label:"Shadow",type:"float",default:1,min:0,max:2,step:.01},{key:"shadowSoft",label:"Shadow softness",type:"float",default:1,min:.3,max:3,step:.05},{key:"background",label:"Background",type:"select",default:"solid",options:[{value:"solid",label:"Solid"},{value:"notebook",label:"Notebook"},{value:"none",label:"None"}]},{key:"bgLight",label:"Light mode",type:"color",default:"#f5f5f7",visibleWhen:{key:"background",value:"solid"}},{key:"bgDark",label:"Dark mode",type:"color",default:"#000000",visibleWhen:{key:"background",value:"solid"}}];var ve=new Set(["image"]),ge=me.filter(o=>!ve.has(o.key)),Yt=Object.fromEntries(ge.map(o=>[o.key,o.default]));var Q=Yt,Ft=Lt.map(o=>o.value),J=Math.PI,be=2048,Te=768,$t=300,Zt=2.4,xe=.05,Qt=.45,vt=30*J/180,ye=.042,O={id(){let o=new Float32Array(16);return o[0]=o[5]=o[10]=o[15]=1,o},mul(o,i){let f=new Float32Array(16);for(let n=0;n<4;n++)for(let a=0;a<4;a++){let t=0;for(let h=0;h<4;h++)t+=o[h*4+a]*i[n*4+h];f[n*4+a]=t}return f},persp(o,i,f,n){let a=1/Math.tan(o/2),t=new Float32Array(16);return t[0]=a/i,t[5]=a,t[10]=(n+f)/(f-n),t[11]=-1,t[14]=2*n*f/(f-n),t},trans(o,i,f){let n=O.id();return n[12]=o,n[13]=i,n[14]=f,n},rotX(o){let i=O.id(),f=Math.cos(o),n=Math.sin(o);return i[5]=f,i[6]=n,i[9]=-n,i[10]=f,i},rotY(o){let i=O.id(),f=Math.cos(o),n=Math.sin(o);return i[0]=f,i[2]=-n,i[8]=n,i[10]=f,i},inv(o){let i=o[0],f=o[1],n=o[2],a=o[3],t=o[4],h=o[5],s=o[6],E=o[7],m=o[8],v=o[9],y=o[10],P=o[11],U=o[12],C=o[13],F=o[14],A=o[15],R=i*h-f*t,d=i*s-n*t,I=i*E-a*t,L=f*s-n*h,g=f*E-a*h,k=n*E-a*s,e=m*C-v*U,D=m*F-y*U,X=m*A-P*U,K=v*F-y*C,H=v*A-P*C,j=y*A-P*F,V=1/(R*j-d*H+I*K+L*X-g*D+k*e),N=new Float32Array(16);return N[0]=(h*j-s*H+E*K)*V,N[1]=(n*H-f*j-a*K)*V,N[2]=(C*k-F*g+A*L)*V,N[3]=(y*g-v*k-P*L)*V,N[4]=(s*X-t*j-E*D)*V,N[5]=(i*j-n*X+a*D)*V,N[6]=(F*I-U*k-A*d)*V,N[7]=(m*k-y*I+P*d)*V,N[8]=(t*H-h*X+E*e)*V,N[9]=(f*X-i*H-a*e)*V,N[10]=(U*g-C*I+A*R)*V,N[11]=(v*I-m*g-P*R)*V,N[12]=(h*D-t*K-s*e)*V,N[13]=(i*K-f*D+n*e)*V,N[14]=(C*d-U*L-F*R)*V,N[15]=(m*L-v*d+y*R)*V,N},xf(o,i,f,n,a){return[o[0]*i+o[4]*f+o[8]*n+o[12]*a,o[1]*i+o[5]*f+o[9]*n+o[13]*a,o[2]*i+o[6]*f+o[10]*n+o[14]*a,o[3]*i+o[7]*f+o[11]*n+o[15]*a]}},B=(o,i,f)=>Math.min(f,Math.max(i,o)),Pt=o=>Math.sqrt(o[0]*o[0]+o[1]*o[1]),re=o=>{let i=Math.sqrt(o[0]*o[0]+o[1]*o[1]+o[2]*o[2]);return[o[0]/i,o[1]/i,o[2]/i]},ft=re([-.45,.6,.66]),Z=re([-.3,.55,.8]),ie=`
uniform vec2 uSize;
uniform vec2 uFoldP;
uniform vec2 uFoldN;
uniform vec2 uFoldG;
uniform float uKappa;
uniform float uR;
uniform float uPeel;
vec2 plane(vec2 uv) { return vec2((uv.x - 0.5) * uSize.x, (0.5 - uv.y) * uSize.y); }
void curl(vec2 p, out vec3 pos, out vec3 nrm) {
  pos = vec3(p, 0.0); nrm = vec3(0.0, 0.0, 1.0);
  if (uPeel < 0.5) return;
  vec2 n0 = uFoldN, f0 = vec2(-n0.y, n0.x);
  float w = dot(p - uFoldG, f0);
  float s0 = dot(p - uFoldP, n0) - uKappa * w * w;
  if (s0 <= 0.0) return;
  vec2 gr = n0 - 2.0 * uKappa * w * f0;
  float gl = length(gr);
  vec2 n = gr / gl;
  float s = s0 / gl;
  vec2 base = p - n * s;
  float th = s / uR;
  if (th < PI) {
    pos = vec3(base + n * (uR * sin(th)), uR * (1.0 - cos(th)));
    nrm = vec3(-n * sin(th), cos(th));
  } else {
    pos = vec3(base - n * (s - PI * uR), 2.0 * uR);
    nrm = vec3(0.0, 0.0, -1.0);
  }
}`,It=`
float hash12(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float vnoise(vec2 p) {
  vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}`,le=`
uniform vec2 uRes;
uniform vec4 uSolid;
vec3 bg(vec2 fc) {
  if (uSolid.w > 0.5) return uSolid.rgb;
  vec2 q = (fc - 0.5 * uRes) / uRes.y, p = fc / uRes.y;
  float v = dot(q, q), px = uRes.y / 900.0;
  vec3 c = vec3(0.988, 0.981, 0.958) * (0.99 + 0.02 * vnoise(p * 220.0));
  float sp = uRes.y / 22.0, yy = mod(fc.y + sp * 0.3, sp), dl = min(yy, sp - yy);
  c = mix(c, vec3(0.70, 0.80, 0.94), (1.0 - smoothstep(0.5 * px, 1.4 * px, dl)) * 0.7);
  float dm = abs(fc.x - uRes.x * 0.18);
  c = mix(c, vec3(0.92, 0.52, 0.54), (1.0 - smoothstep(0.7 * px, 1.7 * px, dm)) * 0.75);
  c *= 1.0 - 0.06 * smoothstep(0.2, 1.1, v);
  return c + (hash12(fc) - 0.5) / 255.0;
}`,Ee=`#version 300 es
void main() { vec2 p = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2); gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0); }`,Se=`#version 300 es
precision highp float;
${It}
${le}
out vec4 o;
void main() { o = vec4(bg(gl_FragCoord.xy), 1.0); }`,Me=`#version 300 es
precision highp float;
#define PI 3.14159265
layout(location = 0) in vec2 aUV;
${ie}
uniform mat4 uModel, uVP;
uniform float uLift, uBase;
uniform vec3 uLs;
out vec2 vUV; out float vH;
void main() {
  vec3 pos, n; curl(plane(aUV), pos, n);
  float h = pos.z + uLift + uBase;
  vec2 xy = pos.xy - uLs.xy / uLs.z * h;
  vUV = aUV; vH = h;
  gl_Position = uVP * uModel * vec4(xy, 0.0, 1.0);
}`,ke=`#version 300 es
precision highp float;
${It}
${le}
uniform sampler2D uMask;
uniform vec2 uSize;
uniform float uUpp, uShadowK, uShadowSoft, uClear;
in vec2 vUV; in float vH;
out vec4 o;
float soft(vec2 uv, float rw) {
  vec2 ruv = rw / uSize;
  float lod = clamp(log2(max(rw / uUpp * 0.3, 1.0)), 0.0, 8.0), acc = 0.0;
  for (int i = 0; i < 12; i++) {
    float a = float(i) * 2.3999632, r = sqrt((float(i) + 0.5) / 12.0);
    vec2 t = uv + vec2(cos(a), sin(a)) * r * ruv;
    acc += textureLod(uMask, t, lod).r * step(0.0, t.x) * step(t.x, 1.0) * step(0.0, t.y) * step(t.y, 1.0);
  }
  return acc / 12.0;
}
void main() {
  float h = max(vH, 0.0);
  float a1 = soft(vUV, (0.010 + h * 0.30) * uShadowSoft);
  float k1 = 0.30 * exp(-h * 14.0) * uShadowK;
  float a2 = soft(vUV, (0.045 + h * 0.55) * uShadowSoft);
  float k2 = 0.20 / (1.0 + h * 1.2) * uShadowK;
  vec3 s = (1.0 - k1 * a1 * vec3(1.0, 0.99, 0.96)) * (1.0 - k2 * a2 * vec3(1.0, 0.985, 0.95));
  if (uClear > 0.5) o = vec4(0.0, 0.0, 0.0, clamp(1.0 - dot(s, vec3(0.3333)), 0.0, 1.0));
  else o = vec4(bg(gl_FragCoord.xy) * s, 1.0);
}`,we=`#version 300 es
precision highp float;
#define PI 3.14159265
layout(location = 0) in vec2 aUV;
${ie}
uniform mat4 uModel, uVP;
uniform float uLift;
out vec2 vUV; out vec3 vN; out vec3 vW; out vec2 vP; out float vH;
void main() {
  vec2 p = plane(aUV);
  vec3 pos, n; curl(p, pos, n);
  vH = pos.z;
  pos.z += uLift;
  vec4 w = uModel * vec4(pos, 1.0);
  vUV = aUV; vP = p; vW = w.xyz; vN = mat3(uModel) * n;
  gl_Position = uVP * w;
}`,_e=`#version 300 es
precision highp float;
#define PI 3.14159265
${It}
uniform sampler2D uFront, uBack, uSdf, uMask;
uniform vec3 uCam, uL1, uLs;
uniform vec2 uSize, uFoldP, uFoldN, uFoldG;
uniform float uR, uPeel, uUpp, uHoloAmt, uFlatDif, uKappa;
uniform float uStyle, uTravel, uShineK, uShineSize, uShadowK, uClear;
uniform vec2 uHp, uPtr;
in vec2 vUV; in vec3 vN; in vec3 vW; in vec2 vP; in float vH;
out vec4 o;

float boxes(vec3 R) {
  return smoothstep(0.935, 0.99, dot(R, normalize(vec3(-0.32, 0.42, 0.85))))
       + smoothstep(0.95, 0.995, dot(R, normalize(vec3(0.50, -0.18, 0.85)))) * 0.55
       + smoothstep(0.90, 0.99, dot(R, normalize(vec3(0.05, 0.75, 0.66)))) * 0.45;
}
float env(vec3 R) { return boxes(R) + 0.06 + 0.06 * R.y; }
vec2 toUV(vec2 p) { return vec2(p.x / uSize.x + 0.5, 0.5 - p.y / uSize.y); }
float maskAt(vec2 p, float blur) {
  vec2 uv = toUV(p), ruv = blur / uSize;
  float lod = clamp(log2(max(blur / uUpp * 0.35, 1.0)), 0.0, 8.0), acc = 0.0;
  for (int i = 0; i < 8; i++) {
    float a = float(i) * 2.3999632, r = sqrt((float(i) + 0.5) / 8.0);
    vec2 t = uv + vec2(cos(a), sin(a)) * r * ruv;
    acc += textureLod(uMask, t, lod).r * step(0.0, t.x) * step(t.x, 1.0) * step(0.0, t.y) * step(t.y, 1.0);
  }
  return acc / 8.0;
}

float flapShadow(vec2 q) {
  vec2 n = uFoldN, f = vec2(-n.y, n.x);
  float wq = dot(q - uFoldG, f);
  float sq = dot(q - uFoldP, n) - uKappa * wq * wq;
  if (sq > 0.0) return 0.0;
  float ls = dot(uLs.xy, n), lf = dot(uLs.xy, f), r = uR, best = 0.0;
  float t = 2.0 * r / uLs.z;
  float sh = sq + ls * t;
  if (sh <= 0.0) best = max(best, maskAt(q + n * (PI * r - sh - sq) + f * (lf * t), 0.012 + t * 0.12) / (1.0 + t * 1.5));
  float A = ls * ls + uLs.z * uLs.z, B = 2.0 * (sq * ls - r * uLs.z), C = sq * sq;
  float disc = B * B - 4.0 * A * C;
  if (disc > 0.0) {
    float sd = sqrt(disc);
    for (int i = 0; i < 2; i++) {
      float tt = (-B + (i == 0 ? -sd : sd)) / (2.0 * A);
      if (tt <= 0.0) continue;
      float s = sq + ls * tt, z = uLs.z * tt;
      float th = atan(s, r - z);
      if (th < 0.0 || th > PI) continue;
      best = max(best, maskAt(q + n * (r * th - sq) + f * (lf * tt), 0.012 + tt * 0.12) / (1.0 + tt * 1.5));
    }
  }
  return best * 0.34 * uShadowK * smoothstep(0.0, 0.7 * r, -sq);
}

void main() {
  float sd = texture(uSdf, vUV).r;
  float fw = max(fwidth(sd), 1e-4);
  float ppw = length(fwidth(vUV * uSize)) / max(uSize.x, uSize.y);
  float alpha = clamp(sd / fw + 0.5, 0.0, 1.0);
  if (alpha <= 0.002) discard;
  vec3 N = normalize(vN);
  vec3 V = normalize(uCam - vW);
  vec3 col;
  if (gl_FrontFacing) {
    vec3 alb = texture(uFront, vUV).rgb;
    alb *= 1.0 - 0.08 * (1.0 - smoothstep(0.0, 1.6 * fw, sd));
    float shade = 1.0;
    if (uPeel > 0.5 && vH < 1e-5) shade = 1.0 - flapShadow(vP);
    float ndl = max(dot(N, uL1), 0.0);
    float lit = ((0.80 + 0.20 * ndl) / uFlatDif) * shade;
    col = alb * lit;
    vec3 R = reflect(-V, N);

    if (uHoloAmt > 0.002) {
      float L = max(uSize.x, uSize.y);
      vec2 pp = (vUV - 0.5) * uSize / L;
      vec2 dv = pp - uPtr;
      float dist = length(dv) / uShineSize;
      vec2 toUv = vec2(L) / uSize;
      float a = uHoloAmt * shade * uShineK;
      if (uStyle < 0.5) {
        float glow = exp(-dist * dist / 0.022) * 0.46 + exp(-dist * dist / 0.09) * 0.12;
        col = 1.0 - (1.0 - col) * (1.0 - clamp(glow * a, 0.0, 1.0));
      } else if (uStyle < 1.5) {
        float glow = exp(-dist * dist / 0.08) * 0.28;
        col = 1.0 - (1.0 - col) * (1.0 - clamp(glow * a, 0.0, 1.0));
        vec2 g = pp * 48.0, id = floor(g), f = fract(g) - 0.5;
        float rnd = hash12(id), on = step(0.80, rnd);
        vec2 oo = (vec2(hash12(id + 7.1), hash12(id + 3.7)) - 0.5) * 0.5;
        vec2 d = abs(f - oo);
        float star = max(0.0, 1.0 - d.x * d.y * 90.0 - length(d) * 2.4);
        star = star * star * (0.6 + 0.8 * hash12(id + 1.3));
        float tw = 0.5 + 0.5 * sin(rnd * 91.0 + uHp.x * 19.0 - uHp.y * 15.0);
        col += star * on * tw * exp(-dist * dist / 0.09) * a * 2.2;
      } else if (uStyle < 2.5) {
        float pool = exp(-dist * dist / 0.05);
        vec2 off = dv * 0.13 * pool * a * toUv;
        vec3 pr = vec3(texture(uFront, vUV + off).r, texture(uFront, vUV).g, texture(uFront, vUV - off).b);
        col = mix(col, pr * lit * (1.0 + 0.10 * pool * a), clamp(pool * a * 1.6, 0.0, 1.0));
      } else if (uStyle < 3.5) {
        float pool = exp(-dist * dist / 0.07);
        float ph = dist * 90.0 - uTravel * 55.0;
        vec2 nd = dv / max(length(dv), 1e-5);
        vec3 rip = texture(uFront, vUV + nd * sin(ph) * 0.011 * pool * a * toUv).rgb * lit;
        rip *= 1.0 + 0.16 * cos(ph) * pool * a;
        rip += pow(max(0.0, cos(ph)), 6.0) * 0.16 * pool * a;
        col = mix(col, rip, clamp(pool * a * 2.0, 0.0, 1.0));
      } else {
        float pool = exp(-dist * dist / 0.05);
        float cell = 1.0 / 70.0;
        vec2 rp = mat2(0.7071, -0.7071, 0.7071, 0.7071) * pp / cell;
        vec2 f = fract(rp) - 0.5;
        vec2 cc = (floor(rp) + 0.5) * cell;
        vec3 ink = texture(uFront, (mat2(0.7071, 0.7071, -0.7071, 0.7071) * cc) * toUv + 0.5).rgb;
        float lum = dot(ink, vec3(0.299, 0.587, 0.114));
        float r = 0.62 * sqrt(1.0 - lum) + 0.08;
        float aa = ppw / cell;
        float dotm = 1.0 - smoothstep(r - aa, r + aa, length(f));
        vec3 ht = mix(vec3(1.0, 0.99, 0.96), ink * 0.85, dotm) * lit;
        col = mix(col, ht, clamp(pool * a * 1.6, 0.0, 1.0));
      }
    }

    float F = 0.04 + 0.96 * pow(1.0 - max(dot(N, V), 0.0), 5.0);
    col += env(normalize(R + vec3(uHp * 0.35, 0.0))) * (F + 0.035) * shade;
    col += pow(max(dot(N, normalize(uL1 + V)), 0.0), 80.0) * 0.30 * shade;
  } else {
    N = -N;
    vec3 paper = texture(uBack, vUV).rgb;
    float ndl = max(dot(N, uL1), 0.0);
    float fl = max(dot(N, V), 0.0);
    col = paper * (0.80 + 0.22 * ndl) * (0.9 + 0.1 * fl);
    col += env(reflect(-V, N)) * 0.035;
  }
  col = clamp(col, 0.0, 1.0);
  o = uClear > 0.5 ? vec4(col * alpha, alpha) : vec4(col, alpha);
}`,at=(o,i)=>{let f=document.createElement("canvas");return f.width=o,f.height=i,f},Mt=1e20;function Jt(o,i,f,n,a){let t=0;n[0]=0,a[0]=-Mt,a[1]=Mt;for(let h=1;h<i;h++){let s=(o[h]+h*h-(o[n[t]]+n[t]*n[t]))/(2*h-2*n[t]);for(;s<=a[t];)t--,s=(o[h]+h*h-(o[n[t]]+n[t]*n[t]))/(2*h-2*n[t]);t++,n[t]=h,a[t]=s,a[t+1]=Mt}t=0;for(let h=0;h<i;h++){for(;a[t+1]<h;)t++;let s=h-n[t];f[h]=s*s+o[n[t]]}}function te(o,i,f){let n=new Float64Array(o*i);for(let m=0;m<o*i;m++)n[m]=f(m)?0:Mt;let a=Math.max(o,i),t=new Float64Array(a),h=new Float64Array(a),s=new Int32Array(a),E=new Float64Array(a+1);for(let m=0;m<o;m++){for(let v=0;v<i;v++)t[v]=n[v*o+m];Jt(t,i,h,s,E);for(let v=0;v<i;v++)n[v*o+m]=h[v]}for(let m=0;m<i;m++){let v=m*o;for(let y=0;y<o;y++)t[y]=n[v+y];Jt(t,o,h,s,E);for(let y=0;y<o;y++)n[v+y]=h[y]}return n}function Re(o,i,f,n,a){let t=Float32Array.from(o),h=new Float32Array(i*f);for(let s=0;s<a;s++){for(let E=0;E<f;E++){let m=E*i,v=0;for(let y=-n;y<=n;y++)v+=t[m+B(y,0,i-1)];for(let y=0;y<i;y++)h[m+y]=v/(2*n+1),v+=t[m+Math.min(i-1,y+n+1)]-t[m+Math.max(0,y-n)]}for(let E=0;E<i;E++){let m=0;for(let v=-n;v<=n;v++)m+=h[B(v,0,f-1)*i+E];for(let v=0;v<f;v++)t[v*i+E]=m/(2*n+1),m+=h[Math.min(f-1,v+n+1)*i+E]-h[Math.max(0,v-n)*i+E]}}return t}function ee(o,i,f){let n=1600/Math.max(i,f),a=Math.max(1,Math.round(i*n)),t=Math.max(1,Math.round(f*n)),h=at(a,t),s=h.getContext("2d",{willReadFrequently:!0});s.imageSmoothingQuality="high",s.drawImage(o,0,0,a,t);let E=s.getImageData(0,0,a,t),m=E.data,v=a*t,y=0;for(let R=3;R<m.length;R+=4)m[R]<250&&y++;y/v<.01&&Ae(m,a,t);let P=a,U=t,C=-1,F=-1;for(let R=0;R<t;R++)for(let d=0;d<a;d++)m[(R*a+d)*4+3]>12&&(d<P&&(P=d),d>C&&(C=d),R<U&&(U=R),R>F&&(F=R));if(C<0)return null;s.putImageData(E,0,0);let A=at(C-P+1,F-U+1);return A.getContext("2d").drawImage(h,P,U,A.width,A.height,0,0,A.width,A.height),A}function Ae(o,i,f){let n=[];for(let d=0;d<i;d++)n.push(d,(f-1)*i+d);for(let d=1;d<f-1;d++)n.push(d*i,d*i+i-1);let a=d=>o[d*4]>>4<<8|o[d*4+1]>>4<<4|o[d*4+2]>>4,t=new Map;for(let d of n)t.set(a(d),(t.get(a(d))||0)+1);let h=0,s=0;for(let[d,I]of t)I>h&&(h=I,s=d);let E=0,m=0,v=0,y=0;for(let d of n)a(d)===s&&(E+=o[d*4],m+=o[d*4+1],v+=o[d*4+2],y++);E/=y,m/=y,v/=y;let P=d=>{let I=o[d*4]-E,L=o[d*4+1]-m,g=o[d*4+2]-v;return Math.sqrt(I*I+L*L+g*g)},U=44,C=0;for(let d of n)P(d)<U&&C++;if(C/n.length<.55){Le(o,i,f);return}let F=new Uint8Array(i*f),A=new Int32Array(i*f),R=0;for(let d of n)!F[d]&&P(d)<U&&(F[d]=1,A[R++]=d);for(;R;){let d=A[--R],I=d%i,L=d/i|0,g=[I>0?d-1:-1,I<i-1?d+1:-1,L>0?d-i:-1,L<f-1?d+i:-1];for(let k of g)k>=0&&!F[k]&&P(k)<U&&(F[k]=1,A[R++]=k)}for(let d=0;d<i*f;d++){if(F[d]){o[d*4+3]=0;continue}let I=d%i,L=d/i|0;if(!(I>0&&F[d-1]||I<i-1&&F[d+1]||L>0&&F[d-i]||L<f-1&&F[d+i]))continue;let k=B((P(d)-U*.5)/(U*1.6),.15,1);o[d*4+3]=Math.round(k*255),o[d*4]=B((o[d*4]-E*(1-k))/k,0,255),o[d*4+1]=B((o[d*4+1]-m*(1-k))/k,0,255),o[d*4+2]=B((o[d*4+2]-v*(1-k))/k,0,255)}}function Le(o,i,f){let n=Math.min(i,f)*.07;for(let a=0;a<f;a++)for(let t=0;t<i;t++){let h=Math.max(n-(t+.5),t+.5-(i-n),0),s=Math.max(n-(a+.5),a+.5-(f-n),0),E=Math.sqrt(h*h+s*s)-n;E>-1&&(o[(a*i+t)*4+3]=Math.round(o[(a*i+t)*4+3]*B(.5-E,0,1)))}}function Pe(o,i,f){let n=o.width,a=o.height,t=Math.max(n,a),h=i.border/ye,s=i.border>0?B(i.border*Math.sqrt(n*a),.024*t*h,.06*t*h):0,E=i.smooth*s,m=s+.07*t+6,v=n+2*m,y=a+2*m,P=Math.max(v,y),U=Math.min(be,f)/P,C=at(Math.round(v*U),Math.round(y*U)),F=C.getContext("2d");F.fillStyle=i.borderColor,F.fillRect(0,0,C.width,C.height),F.imageSmoothingQuality="high",F.drawImage(o,m*U,m*U,n*U,a*U);let A=Te/P,R=Math.round(v*A),d=Math.round(y*A),I=R*d,L=s*A,g=E*A,k=Math.ceil(g)+3,e=R+2*k,D=d+2*k,X=e*D,K=at(e,D),H=K.getContext("2d",{willReadFrequently:!0});H.imageSmoothingQuality="high",H.drawImage(o,k+m*A,k+m*A,n*A,a*A);let j=H.getImageData(0,0,e,D).data,V=te(e,D,M=>j[M*4+3]>90),N=new Uint8Array(X),gt=(L+g)*(L+g);for(let M=0;M<X;M++)N[M]=V[M]<=gt?1:0;let rt=new Uint8Array(X),Y=new Int32Array(X),ut=0,q=M=>{!N[M]&&!rt[M]&&(rt[M]=1,Y[ut++]=M)};for(let M=0;M<e;M++)q(M),q((D-1)*e+M);for(let M=0;M<D;M++)q(M*e),q(M*e+e-1);for(;ut;){let M=Y[--ut],W=M%e,$=M/e|0;W>0&&q(M-1),W<e-1&&q(M+1),$>0&&q(M-e),$<D-1&&q(M+e)}for(let M=0;M<X;M++)rt[M]||(N[M]=1);let bt=te(e,D,M=>!N[M]),et=new Float32Array(I),it=new Float32Array(I);for(let M=0;M<d;M++)for(let W=0;W<R;W++){let $=M*R+W,ot=(M+k)*e+W+k;et[$]=N[ot]?Math.sqrt(bt[ot])-.5-g:L+.5-Math.sqrt(V[ot]),it[$]=B(et[$]+.5,0,1)}let kt=Re(it,R,d,Math.max(1,Math.round(R*.005)),3),tt=new Uint8Array(I);for(let M=0;M<I;M++)tt[M]=Math.round(B(kt[M],0,1)*255);let dt=Zt*v/P,ht=Zt*y/P;return{art:o,front:C,back:se(C.width,C.height,i),sdf:et,mask:tt,gw:R,gh:d,w:dt,h:ht,upp:dt/R}}function se(o,i,f){let n=at(Math.max(64,Math.round(o/2)),Math.max(64,Math.round(i/2))),a=n.getContext("2d");a.fillStyle=f.backPaper,a.fillRect(0,0,n.width,n.height);let t=String(f.backText||"").trim();if(!t)return n;a.setTransform(-1,0,0,1,n.width,0),a.translate(n.width/2,n.height/2),a.rotate(-.42);let h=Math.max(n.width,n.height)*.042;a.font=`600 ${h}px -apple-system, BlinkMacSystemFont, "SF Pro Text", Helvetica, Arial, sans-serif`,a.fillStyle=f.backInk,a.textAlign="center",a.textBaseline="middle";let s=Math.max(h*6.8,a.measureText(t).width+h*2.2),E=Math.hypot(n.width,n.height);for(let m=-E/2,v=0;m<E/2;m+=h*2.6,v++)for(let y=-E/2+v%2*s*.5;y<E/2+s;y+=s)a.fillText(t,y,m);return n}function Fe(o,i,f,n,a,t,h){o.beginPath();for(let s=0;s<h*2;s++){let E=t-J/2+s*J/h,m=s%2?a:n;s?o.lineTo(i+Math.cos(E)*m,f+Math.sin(E)*m):o.moveTo(i+Math.cos(E)*m,f+Math.sin(E)*m)}o.closePath()}function St(o,i,f,n,a){o.beginPath(),o.moveTo(i+n,f),o.quadraticCurveTo(i,f,i,f+n),o.quadraticCurveTo(i,f,i-n,f),o.quadraticCurveTo(i,f,i,f-n),o.quadraticCurveTo(i,f,i+n,f),o.closePath(),o.lineWidth=n*.34,o.strokeStyle=a,o.stroke(),o.fillStyle="#ffe95c",o.fill()}function Ie(){let f="#15121c",n=at(1800,1150),a=n.getContext("2d");a.lineJoin="round",a.lineCap="round";let t=(g,k,e)=>{a.beginPath(),a.moveTo(430,905+g),a.bezierCurveTo(760,800+g,1180,790+g,1560,665+g),a.lineWidth=k,a.strokeStyle=e,a.stroke()};t(0,200,f),t(-44,74,"#39b6ff"),t(42,74,"#ff5aa8"),Fe(a,390,875,215,92,-.3,5),a.lineWidth=40,a.strokeStyle=f,a.stroke();let h=a.createLinearGradient(0,660,0,1080);h.addColorStop(0,"#fff27a"),h.addColorStop(1,"#ffc21a"),a.fillStyle=h,a.fill();let s="Peel me!",E=["#ff3b30","#ff8a00","#ffc800","#2fc55a",null,"#0a84ff","#9b5cf6","#ff2d78"],m=300;a.font=`900 ${m}px "Arial Rounded MT Bold", "SF Pro Rounded", ui-rounded, "Nunito", "Arial Black", system-ui, sans-serif`,a.textAlign="center",a.textBaseline="alphabetic";let v=[...s].map(g=>a.measureText(g).width),y=-4,P=v.reduce((g,k)=>g+k,0)+y*(s.length-1),U=1800/2+40,C=640,F=95,A=P/2,R=[];for(let g=0,k=U-A;g<s.length;g++){let e=k+v[g]/2,D=(e-U)/A;R.push({ch:s[g],x:e,y:C-F*(1-D*D),ang:Math.atan(2*F*D/A),col:E[g]}),k+=v[g]+y}let d=g=>R.forEach(k=>{k.ch!==" "&&(a.save(),a.translate(k.x,k.y),a.rotate(k.ang),g(k),a.restore())});d(g=>{a.lineWidth=62,a.strokeStyle=f,a.strokeText(g.ch,0,20),a.fillStyle=f,a.fillText(g.ch,0,20)}),d(g=>{a.lineWidth=54,a.strokeStyle=f,a.strokeText(g.ch,0,0)}),d(g=>{a.fillStyle=g.col,a.fillText(g.ch,0,0)});let I=at(1800,1150),L=I.getContext("2d");return L.font=a.font,L.textAlign="center",R.forEach(g=>{if(g.ch===" ")return;L.setTransform(1,0,0,1,0,0),L.globalCompositeOperation="source-over",L.clearRect(0,0,1800,1150),L.translate(g.x,g.y),L.rotate(g.ang),L.fillStyle="#fff",L.fillText(g.ch,0,0),L.globalCompositeOperation="source-in";let k=L.createLinearGradient(0,-m*.74,0,-m*.28);k.addColorStop(0,"rgba(255,255,255,0.6)"),k.addColorStop(1,"rgba(255,255,255,0)"),L.fillStyle=k,L.fillRect(-m,-m*1.2,m*2,m*2),a.drawImage(I,0,0)}),St(a,1620,300,70,f),St(a,250,430,56,f),St(a,1470,900,58,f),St(a,930,200,44,f),n}function Ue(o){let i=globalThis.MF_STICKER_FILES;return i&&typeof o=="string"&&i[o.trim()]?i[o.trim()]:o}function Ce(o){return new Promise((i,f)=>{let n=new Image,a=String(Ue(o)).trim();!a.startsWith("data:")&&!a.startsWith("blob:")&&(n.crossOrigin="anonymous"),n.decoding="async",n.onload=()=>i(n),n.onerror=()=>f(new Error("image failed: "+a.slice(0,80))),n.src=a})}function oe(o){let i={...Q};for(let f of Object.keys(Q)){if(!(f in o)||o[f]==null)continue;let n=Q[f],a=o[f];if(typeof n=="number"){let t=Number(a);Number.isFinite(t)&&(i[f]=t)}else typeof n=="boolean"?i[f]=a===!0||a==="true"||a==="":i[f]=String(a)}Ft.includes(i.shine)||(i.shine=Q.shine),Ne.includes(i.background)||(i.background=Q.background);for(let f of["borderColor","backInk","backPaper","bgLight","bgDark"])/^#[0-9a-fA-F]{6}$/.test(i[f])||(i[f]=Q[f]);return i.backText=String(i.backText??"").replace(/[\r\n\t]+/g," ").slice(0,40),i}var Ne=["solid","notebook","none"];function ne(o){let i=(getComputedStyle(o).colorScheme||"").trim();return i==="dark"||i==="only dark"?!0:i==="light"||i==="only light"?!1:typeof matchMedia=="function"&&matchMedia("(prefers-color-scheme: dark)").matches}function Ve(o){let i=parseInt(String(o).slice(1),16);return[(i>>16&255)/255,(i>>8&255)/255,(i&255)/255]}var ae=["border","borderColor","smooth"],De=["backText","backInk","backPaper"];function Ut(o,i,f={}){let n=oe(i||{}),a=document.createElement("canvas");a.style.cssText="position:absolute;left:0;top:0;width:100%;height:100%;display:block;touch-action:none;outline:none",o.appendChild(a);let t=a.getContext("webgl2",{antialias:!0,alpha:!0,premultipliedAlpha:!0,powerPreference:"high-performance"}),h=null,s=null,E=null,m=0,v=0,y=0,P=!1,U=!1,C=!1,F=ne(o),A=1,R=1,d=1,I=8,L=O.id(),g=O.id(),k=0,e={mode:"idle",G:[0,0],m:[1,0],v:[0,0],vel:[0,0],vT:[0,0],fold:null,pos:[0,0],posVel:[0,0],posT:[0,0],tilt:[0,0],tiltVel:[0,0],tiltT:[0,0],hp:[0,0],hpVel:[0,0],hpT:[0,0],ptr:[0,0],travel:0,glow:0,glowT:0,lastAim:null,lift:0,liftVel:0,liftT:0,pointer:null,moveOff:[0,0],lastMove:null,moveFrom:null};function D(r,l){let c=t.createShader(r);if(t.shaderSource(c,l),t.compileShader(c),!t.getShaderParameter(c,t.COMPILE_STATUS))throw new Error(t.getShaderInfoLog(c)||"shader failed");return c}function X(r,l){let c=t.createProgram();if(t.attachShader(c,D(t.VERTEX_SHADER,r)),t.attachShader(c,D(t.FRAGMENT_SHADER,l)),t.linkProgram(c),!t.getProgramParameter(c,t.LINK_STATUS))throw new Error(t.getProgramInfoLog(c)||"link failed");let u={};for(let p=0,T=t.getProgramParameter(c,t.ACTIVE_UNIFORMS);p<T;p++){let b=t.getActiveUniform(c,p).name.replace(/\[0\]$/,"");u[b]=t.getUniformLocation(c,b)}return{p:c,u}}function K(){h={bg:X(Ee,Se),shadow:X(Me,ke),sticker:X(we,_e),empty:t.createVertexArray(),aniso:t.getExtension("EXT_texture_filter_anisotropic"),maxTex:t.getParameter(t.MAX_TEXTURE_SIZE)},t.pixelStorei(t.UNPACK_ALIGNMENT,1)}function H(r,l){let c=t.createTexture();return t.bindTexture(t.TEXTURE_2D,c),t.pixelStorei(t.UNPACK_PREMULTIPLY_ALPHA_WEBGL,!1),t.texImage2D(t.TEXTURE_2D,0,t.RGBA,t.RGBA,t.UNSIGNED_BYTE,r),t.texParameteri(t.TEXTURE_2D,t.TEXTURE_WRAP_S,t.CLAMP_TO_EDGE),t.texParameteri(t.TEXTURE_2D,t.TEXTURE_WRAP_T,t.CLAMP_TO_EDGE),t.texParameteri(t.TEXTURE_2D,t.TEXTURE_MAG_FILTER,t.LINEAR),l?(t.generateMipmap(t.TEXTURE_2D),t.texParameteri(t.TEXTURE_2D,t.TEXTURE_MIN_FILTER,t.LINEAR_MIPMAP_LINEAR),h.aniso&&t.texParameterf(t.TEXTURE_2D,h.aniso.TEXTURE_MAX_ANISOTROPY_EXT,Math.min(8,t.getParameter(h.aniso.MAX_TEXTURE_MAX_ANISOTROPY_EXT)))):t.texParameteri(t.TEXTURE_2D,t.TEXTURE_MIN_FILTER,t.LINEAR),c}function j(r,l,c,u,p,T){let b=t.createTexture();return t.bindTexture(t.TEXTURE_2D,b),t.texImage2D(t.TEXTURE_2D,0,c,r,l,0,t.RED,u,p),t.texParameteri(t.TEXTURE_2D,t.TEXTURE_WRAP_S,t.CLAMP_TO_EDGE),t.texParameteri(t.TEXTURE_2D,t.TEXTURE_WRAP_T,t.CLAMP_TO_EDGE),t.texParameteri(t.TEXTURE_2D,t.TEXTURE_MAG_FILTER,t.LINEAR),T?(t.generateMipmap(t.TEXTURE_2D),t.texParameteri(t.TEXTURE_2D,t.TEXTURE_MIN_FILTER,t.LINEAR_MIPMAP_LINEAR)):t.texParameteri(t.TEXTURE_2D,t.TEXTURE_MIN_FILTER,t.LINEAR),b}function V(r,l,c,u,p,T){let b=new Float32Array((p+1)*(T+1)*2);for(let _=0,x=0;_<=T;_++)for(let G=0;G<=p;G++)b[x++]=r+(l-r)*G/p,b[x++]=c+(u-c)*_/T;let S=new Uint32Array(p*T*6);for(let _=0,x=0;_<T;_++)for(let G=0;G<p;G++){let nt=_*(p+1)+G,st=nt+1,ct=nt+p+1,pe=ct+1;S[x++]=nt,S[x++]=ct,S[x++]=st,S[x++]=st,S[x++]=ct,S[x++]=pe}let w={vao:t.createVertexArray(),vb:t.createBuffer(),ib:t.createBuffer(),count:S.length};return t.bindVertexArray(w.vao),t.bindBuffer(t.ARRAY_BUFFER,w.vb),t.bufferData(t.ARRAY_BUFFER,b,t.STATIC_DRAW),t.enableVertexAttribArray(0),t.vertexAttribPointer(0,2,t.FLOAT,!1,0,0),t.bindBuffer(t.ELEMENT_ARRAY_BUFFER,w.ib),t.bufferData(t.ELEMENT_ARRAY_BUFFER,S,t.STATIC_DRAW),t.bindVertexArray(null),w}function N(r){if(!(!r||!r.gpu)){if(!P){for(let l of["front","back","sdf","mask"])t.deleteTexture(r.gpu[l]);for(let l of[r.gpu.mesh,r.gpu.shade])t.deleteVertexArray(l.vao),t.deleteBuffer(l.vb),t.deleteBuffer(l.ib)}r.gpu=null}}function gt(r){let l={front:H(r.front,!0),back:H(r.back,!0),sdf:j(r.gw,r.gh,t.R16F,t.FLOAT,r.sdf,!1),mask:j(r.gw,r.gh,t.R8,t.UNSIGNED_BYTE,r.mask,!0)},c=Math.max(r.w,r.h),u=Math.max(8,Math.round($t*r.w/c)),p=Math.max(8,Math.round($t*r.h/c));l.mesh=V(0,1,0,1,u,p);let T=Qt/r.w,b=Qt/r.h;l.shade=V(-T,1+T,-b,1+b,Math.round(u*.7*(1+2*T)),Math.round(p*.7*(1+2*b))),r.gpu=l}let rt=()=>s?n.curl*Math.sqrt(s.w*s.h):.1;function Y(){let r=o.getBoundingClientRect();A=Math.max(1,r.width),R=Math.max(1,r.height),d=Math.min(globalThis.devicePixelRatio||1,2),a.width=Math.max(1,Math.round(A*d)),a.height=Math.max(1,Math.round(R*d));let l=A/R,c=Math.tan(vt/2),u=n.fit,p=s?s.w:2.4,T=s?s.h:1.6;I=Math.max(T/2/u/c,p/2/u/(c*l)),L=O.mul(O.persp(vt,l,.1,100),O.trans(0,0,-I)),z()}let ut=r=>{let l=B(r/.3,0,1);return rt()*(.38+.62*l*l*(3-2*l))};function q(r){let l=Pt(r);if(l<1e-7||!s)return null;let c=ut(l),u;if(l>=J*c)u=(l+J*c)/2;else{let S=l,w=J*c;for(let _=0;_<40;_++){let x=(S+w)/2;x-l-c*Math.sin(x/c)>0?w=x:S=x}u=(S+w)/2}let p=[-r[0]/l,-r[1]/l],T=u/c,b=(n.peelStart+n.peelWidth*u)*Math.sqrt(s.w*s.h)/1.9;return{P:[e.G[0]-p[0]*u,e.G[1]-p[1]*u],n:p,l:u,r:c,kappa:u/(b*b),hG:T<J?c*(1-Math.cos(T)):2*c}}function bt(r,l){let c=-(r[0]*l[0]+r[1]*l[1]),u=r[0]+l[0]*c,p=r[1]+l[1]*c;c<0&&(c=-c*.6);let T=c*Math.tan(n.maxAngle*J/180),b=Math.sqrt(u*u+p*p);if(b>T){let G=b>0?T/b:0;u*=G,p*=G}let S=-l[0]*c+u,w=-l[1]*c+p,_=Math.sqrt(S*S+w*w),x=n.maxPull*Math.max(s.w,s.h);return _>x&&(S*=x/_,w*=x/_),[S,w]}function et(r,l,c){let u=r/A*2-1,p=1-l/R*2,T=O.inv(O.mul(L,c)),b=O.xf(T,u,p,-1,1),S=O.xf(T,u,p,1,1),w=[b[0]/b[3],b[1]/b[3],b[2]/b[3]],_=[S[0]/S[3],S[1]/S[3],S[2]/S[3]];return{o:w,d:[_[0]-w[0],_[1]-w[1],_[2]-w[2]]}}let it=(r,l)=>{let c=(l-r.o[2])/r.d[2];return[r.o[0]+r.d[0]*c,r.o[1]+r.d[1]*c]};function kt(r,l){r=B(r,0,s.gw-1.001),l=B(l,0,s.gh-1.001);let c=Math.floor(r),u=Math.floor(l),p=r-c,T=l-u,b=u*s.gw+c,S=s.sdf;return(S[b]*(1-p)+S[b+1]*p)*(1-T)+(S[b+s.gw]*(1-p)+S[b+s.gw+1]*p)*T}function tt(r){let l=(r[0]/s.w+.5)*s.gw-.5,c=(.5-r[1]/s.h)*s.gh-.5,u=Math.max(0,-l,-c,l-(s.gw-1),c-(s.gh-1));return(kt(l,c)-u)*s.upp}function dt(r){let l=s.upp*1.5,c=tt([r[0]+l,r[1]])-tt([r[0]-l,r[1]]),u=tt([r[0],r[1]+l])-tt([r[0],r[1]-l]),p=Math.sqrt(c*c+u*u);if(p<1e-9){let T=Pt(r)||1;return[r[0]/T,r[1]/T]}return[-c/p,-u/p]}function ht(r,l){let c=it(et(r,l,g),e.lift);return{p:c,sd:tt(c)}}let M=r=>r.sd>-xe&&r.sd<n.grabZone;function W(r,l){let c=et(r,l,g),u=e.fold?e.fold.hG:0,p=[0,0];for(let T=0;T<3;T++){let b=it(c,e.lift+u);p=bt([b[0]-e.G[0],b[1]-e.G[1]],e.m);let S=q(p);u=S?S.hG:0}return p}let $=(r,l)=>it(et(r,l,O.id()),0),ot=r=>{let l=a.getBoundingClientRect();return[r.clientX-l.left,r.clientY-l.top]},Vt="";function pt(r){r!==Vt&&(a.style.cursor=r,Vt=r)}function Dt(r,l){if(!s)return;let c=O.xf(L,e.pos[0],e.pos[1],0,1),u=(c[0]/c[3]*.5+.5)*A,p=(.5-c[1]/c[3]*.5)*R,T=R/(2*Math.tan(vt/2)*I),b=s.w/2*T,S=s.h/2*T,w=B((r-u)/(b*1.2),-1.2,1.2),_=B((p-l)/(S*1.2),-1.2,1.2);e.hpT=[w,_],e.hp=[w,_],e.hpVel=[0,0];let x=ht(r,l),G=Math.max(s.w,s.h),nt=[x.p[0]/G,-x.p[1]/G];e.travel+=Math.min(.2,Math.hypot(nt[0]-e.ptr[0],nt[1]-e.ptr[1])),e.ptr=nt;let st=e.lastAim;e.lastAim=[r,l],st&&Math.abs(w)<1.25&&Math.abs(_)<1.25&&(e.glowT=Math.min(1,e.glowT+Math.hypot(r-st[0],l-st[1])/40));let ct=n.tilt*J/180;e.mode!=="move"&&(e.tiltT=[-B(_,-1,1)*ct,B(w,-1,1)*ct])}function Ot(r,l){if(!s)return;Dt(r,l);let c=ht(r,l);pt(M(c)?"grab":n.movable&&c.sd>=n.grabZone?"move":"default")}function Bt(r){if(!s)return;let[l,c]=ot(r);try{a.setPointerCapture(r.pointerId)}catch{}if(e.pointer=r.pointerId,(e.mode==="release"||e.mode==="peel")&&Pt(e.v)>.004){e.mode="peel",e.vT=W(l,c),pt("grabbing"),z();return}let u=ht(l,c);if(M(u)){let p=dt(u.p),T=Math.max(u.sd,.004);e.G=[u.p[0]+p[0]*(u.sd-T),u.p[1]+p[1]*(u.sd-T)],e.m=p,e.v=[0,0],e.vel=[0,0],e.mode="peel",e.vT=W(l,c),pt("grabbing")}else if(n.movable&&u.sd>=n.grabZone){e.mode="move",e.v=[0,0],e.vel=[0,0],e.vT=[0,0];let p=$(l,c);e.moveOff=[p[0]-e.pos[0],p[1]-e.pos[1]],e.lastMove={x:p[0],y:p[1],t:performance.now()},e.moveFrom=[l,c],pt("grabbing")}else e.pointer=null;z()}function Gt(r){if(!s)return;let[l,c]=ot(r);if(Dt(l,c),e.pointer===r.pointerId&&e.mode==="peel")e.vT=W(l,c);else if(e.pointer===r.pointerId&&e.mode==="move"){if(e.moveFrom&&Math.hypot(l-e.moveFrom[0],c-e.moveFrom[1])<4)return;e.moveFrom=null,e.liftT=n.moveLift;let u=$(l,c),p=performance.now(),T=[I*Math.tan(vt/2)*(A/R)*.9,I*Math.tan(vt/2)*.9];e.posT=[B(u[0]-e.moveOff[0],-T[0],T[0]),B(u[1]-e.moveOff[1],-T[1],T[1])];let b=Math.max(8,p-e.lastMove.t)/1e3,S=(u[0]-e.lastMove.x)/b,w=(u[1]-e.lastMove.y)/b;e.tiltT=[B(-w*.05,-.25,.25),B(S*.05,-.25,.25)],e.lastMove={x:u[0],y:u[1],t:p}}else e.pointer==null&&Ot(l,c);z()}function Tt(r){if(e.pointer===r.pointerId){if(e.pointer=null,e.mode==="peel"?(e.mode="release",e.vT=[0,0],e.vel=[0,0]):e.mode==="move"&&(e.mode="idle",e.liftT=0),r.pointerType==="touch")wt();else{let[l,c]=ot(r);Ot(l,c)}z()}}function wt(){e.pointer==null&&(e.tiltT=[0,0],e.hpT=[0,0],e.lastAim=null,pt("default"),z())}function Xt(){n.movable&&(e.posT=[0,0],z())}a.addEventListener("pointerdown",Bt),a.addEventListener("pointermove",Gt),a.addEventListener("pointerup",Tt),a.addEventListener("pointercancel",Tt),a.addEventListener("pointerleave",wt),a.addEventListener("dblclick",Xt);function mt(r,l,c,u,p,T){let b=u*(c-r)-2*Math.sqrt(u)*p*l;return l+=b*T,[r+l*T,l]}function Ht(r){let l=!1,c=1/480,u=r;for(;u>1e-6;){let b=Math.min(c,u);u-=b;let S=e.mode==="peel"?[n.grip,.9]:[n.returnSpeed,1];for(let x=0;x<2;x++)[e.v[x],e.vel[x]]=mt(e.v[x],e.vel[x],e.vT[x],S[0],S[1],b);let w=e.m;-(e.v[0]*w[0]+e.v[1]*w[1])<=0&&(e.v=[0,0],e.vel=[0,0]);for(let x=0;x<2;x++)[e.pos[x],e.posVel[x]]=mt(e.pos[x],e.posVel[x],e.posT[x],600,.9,b),[e.tilt[x],e.tiltVel[x]]=mt(e.tilt[x],e.tiltVel[x],e.tiltT[x],120,.7,b),[e.hp[x],e.hpVel[x]]=mt(e.hp[x],e.hpVel[x],e.hpT[x],90,.85,b);[e.lift,e.liftVel]=mt(e.lift,e.liftVel,e.liftT,170,.5,b),e.lift<0&&(e.lift=0,e.liftVel=e.liftVel<0?-e.liftVel*.28:e.liftVel)}e.mode==="move"&&(e.tiltT=[e.tiltT[0]*.9,e.tiltT[1]*.9]),e.glowT*=Math.exp(-r/Math.max(.05,n.shineFade)),e.glow+=(e.glowT-e.glow)*(1-Math.exp(-r/.08)),e.glowT<.003&&e.glow<.003?(e.glowT=0,e.glow=0):l=!0;let p=Math.abs(e.v[0]-e.vT[0])+Math.abs(e.v[1]-e.vT[1]),T=Math.abs(e.vel[0])+Math.abs(e.vel[1]);p>2e-6||T>2e-4?l=!0:e.mode==="release"&&(e.v=[0,0],e.vel=[0,0],e.mode="idle");for(let b=0;b<2;b++)(Math.abs(e.pos[b]-e.posT[b])>1e-5||Math.abs(e.posVel[b])>1e-4)&&(l=!0),(Math.abs(e.tilt[b]-e.tiltT[b])>1e-5||Math.abs(e.tiltVel[b])>1e-4)&&(l=!0),(Math.abs(e.hp[b]-e.hpT[b])>1e-4||Math.abs(e.hpVel[b])>.001)&&(l=!0);return(Math.abs(e.lift-e.liftT)>1e-5||Math.abs(e.liftVel)>1e-4)&&(l=!0),e.mode==="move"&&Math.abs(e.tiltT[0])+Math.abs(e.tiltT[1])>1e-4&&(l=!0),e.fold=q(e.v),l}function z(){!v&&!P&&!U&&!C&&t&&(y=performance.now(),v=requestAnimationFrame(zt))}function zt(r){v=0;let l=Math.min(.05,Math.max(0,(r-y)/1e3));y=r;let c=s?Ht(l):!1;xt(),c&&(v=requestAnimationFrame(zt))}function xt(){if(!t||P||!h)return;let r=n.background==="none",l=n.background==="solid"?Ve(F?n.bgDark:n.bgLight):null;if(t.bindFramebuffer(t.FRAMEBUFFER,null),t.viewport(0,0,a.width,a.height),t.colorMask(!0,!0,!0,!0),r?t.clearColor(0,0,0,0):t.clearColor(.95,.95,.96,1),t.clear(t.COLOR_BUFFER_BIT|t.DEPTH_BUFFER_BIT),t.disable(t.DEPTH_TEST),t.disable(t.BLEND),t.disable(t.CULL_FACE),r||(t.useProgram(h.bg.p),t.uniform2f(h.bg.u.uRes,a.width,a.height),t.uniform4f(h.bg.u.uSolid,l?l[0]:0,l?l[1]:0,l?l[2]:0,l?1:0),t.bindVertexArray(h.empty),t.drawArrays(t.TRIANGLES,0,3)),!s||!s.gpu)return;g=O.mul(O.trans(e.pos[0],e.pos[1],0),O.mul(O.rotX(e.tilt[0]),O.rotY(e.tilt[1])));let c=[g[0]*Z[0]+g[1]*Z[1]+g[2]*Z[2],g[4]*Z[0]+g[5]*Z[1]+g[6]*Z[2],g[8]*Z[0]+g[9]*Z[1]+g[10]*Z[2]],u=e.fold,p=s.gpu,T=_=>{t.uniformMatrix4fv(_.uModel,!1,g),t.uniformMatrix4fv(_.uVP,!1,L),t.uniform2f(_.uSize,s.w,s.h),t.uniform2f(_.uFoldP,u?u.P[0]:0,u?u.P[1]:0),t.uniform2f(_.uFoldN,u?u.n[0]:1,u?u.n[1]:0),t.uniform1f(_.uR,u?u.r:rt()),t.uniform1f(_.uPeel,u?1:0),t.uniform2f(_.uFoldG,e.G[0],e.G[1]),t.uniform1f(_.uKappa,u?u.kappa:0),t.uniform1f(_.uLift,e.lift),t.uniform3f(_.uLs,c[0],c[1],c[2]),t.uniform1f(_.uUpp,s.upp),t.uniform1f(_.uShadowK,n.shadow),t.uniform1f(_.uClear,r?1:0)};t.activeTexture(t.TEXTURE0),t.bindTexture(t.TEXTURE_2D,p.front),t.activeTexture(t.TEXTURE1),t.bindTexture(t.TEXTURE_2D,p.back),t.activeTexture(t.TEXTURE2),t.bindTexture(t.TEXTURE_2D,p.sdf),t.activeTexture(t.TEXTURE3),t.bindTexture(t.TEXTURE_2D,p.mask);let b=_=>{t.bindVertexArray(_.vao),t.drawElements(t.TRIANGLES,_.count,t.UNSIGNED_INT,0)},S=h.shadow;t.useProgram(S.p),T(S.u),t.uniform2f(S.u.uRes,a.width,a.height),t.uniform4f(S.u.uSolid,l?l[0]:0,l?l[1]:0,l?l[2]:0,l?1:0),t.uniform1i(S.u.uMask,3),t.uniform1f(S.u.uBase,.03),t.uniform1f(S.u.uShadowSoft,n.shadowSoft),t.enable(t.BLEND),t.blendEquation(r?t.MAX:t.MIN),b(p.shade),t.blendEquation(t.FUNC_ADD),t.disable(t.BLEND);let w=h.sticker;t.useProgram(w.p),T(w.u),t.uniform1i(w.u.uFront,0),t.uniform1i(w.u.uBack,1),t.uniform1i(w.u.uSdf,2),t.uniform1i(w.u.uMask,3),t.uniform3f(w.u.uCam,0,0,I),t.uniform3f(w.u.uL1,ft[0],ft[1],ft[2]),t.uniform1f(w.u.uHoloAmt,e.glow),t.uniform1f(w.u.uStyle,Math.max(0,Ft.indexOf(n.shine))),t.uniform1f(w.u.uTravel,e.travel),t.uniform1f(w.u.uShineK,n.shineStrength),t.uniform1f(w.u.uShineSize,Math.max(.05,n.shineSize)),t.uniform2f(w.u.uHp,e.hp[0],e.hp[1]),t.uniform2f(w.u.uPtr,e.ptr[0],e.ptr[1]),t.uniform1f(w.u.uFlatDif,.8+.2*Math.max(0,g[8]*ft[0]+g[9]*ft[1]+g[10]*ft[2])),t.enable(t.DEPTH_TEST),t.depthFunc(t.LEQUAL),r?(t.enable(t.BLEND),t.blendFunc(t.ONE,t.ONE_MINUS_SRC_ALPHA)):(t.enable(t.SAMPLE_ALPHA_TO_COVERAGE),t.colorMask(!0,!0,!0,!1)),b(p.mesh),t.disable(t.SAMPLE_ALPHA_TO_COVERAGE),t.disable(t.BLEND),t.disable(t.DEPTH_TEST),t.colorMask(!0,!0,!0,!0),t.bindVertexArray(null)}function ce(r,l){N(s),s=r,gt(s),Object.assign(e,{mode:"idle",v:[0,0],vel:[0,0],vT:[0,0],fold:null}),l&&(Object.assign(e,{pos:[0,0],posT:[0,0],posVel:[0,0]}),n.dropIn&&(e.lift=.5,e.liftVel=0,e.liftT=0)),Y()}function qt(r){!E||!t||P||ce(Pe(E,n,h.maxTex),r)}async function _t(r){let l=++m,c;if(r){let u=await Ce(r);if(l!==m||C)return!1;if(c=ee(u,u.naturalWidth||1200,u.naturalHeight||1200),!c)throw new Error("the picture is empty")}else c=ee(Ie(),1800,1150);return E=c,qt(!0),!0}let Rt=0;function fe(){if(s){if(e.mode!=="peel"){let r=-1/0,l=null;for(let u=1;u<s.gh-1;u+=2)for(let p=1;p<s.gw-1;p+=2){let T=s.sdf[u*s.gw+p];T>0&&T<1.5&&p/s.gw*s.w+u/s.gh*s.h>r&&(r=p/s.gw*s.w+u/s.gh*s.h,l=[((p+.5)/s.gw-.5)*s.w,(.5-(u+.5)/s.gh)*s.h])}if(!l)return;e.m=dt(l),e.G=[l[0]-e.m[0]*.004,l[1]-e.m[1]*.004],e.v=[0,0],e.vel=[0,0],e.mode="peel";let c=.5*Math.max(s.w,s.h);e.vT=bt([-e.m[0]*c,-e.m[1]*c],e.m)}clearTimeout(Rt),Rt=setTimeout(()=>{e.pointer==null&&e.mode==="peel"&&(e.mode="release",e.vT=[0,0],e.vel=[0,0],z())},1800),z()}}function ue(r){let l=n;n=oe({...n,...r}),ae.some(c=>l[c]!==n[c])&&(clearTimeout(k),k=setTimeout(()=>qt(!1),60)),!ae.some(c=>l[c]!==n[c])&&De.some(c=>l[c]!==n[c])&&s&&s.gpu&&!P&&(s.back=se(s.front.width,s.front.height,n),t.deleteTexture(s.gpu.back),s.gpu.back=H(s.back,!0),e.mode==="idle"&&e.pointer==null&&fe()),l.fit!==n.fit&&Y(),l.movable&&!n.movable&&(e.posT=[0,0]),l.shine!==n.shine&&(e.glowT=1,e.hpT=e.hp=[.35,.25],e.ptr=[.16,-.08]),z()}let yt=typeof ResizeObserver<"u"?new ResizeObserver(()=>Y()):null;yt&&yt.observe(o);let lt=typeof matchMedia=="function"?matchMedia("(prefers-color-scheme: dark)"):null,At=()=>{let r=ne(o);r!==F&&(F=r,z())};lt&&lt.addEventListener&&lt.addEventListener("change",At);let Et=typeof MutationObserver<"u"?new MutationObserver(At):null;Et&&Et.observe(document.documentElement,{attributes:!0,attributeFilter:["class","style","data-theme"]});function Wt(r){r.preventDefault(),P=!0,v&&cancelAnimationFrame(v),v=0}function Kt(){P=!1,K(),s&&(s.gpu=null,gt(s)),Y()}a.addEventListener("webglcontextlost",Wt),a.addEventListener("webglcontextrestored",Kt);let jt=(async()=>{if(!t)throw new Error("This browser has no WebGL 2.");K(),Y();try{await _t(f.image||null)}catch(r){console.warn("[peel-sticker]",r),await _t(null)}f.onReady&&!C&&f.onReady()})();async function de(r={}){if(await jt,!t||P||!s||!s.gpu)return{};let l=Math.max(8,Math.round(r.width||300)),c=Math.max(8,Math.round(r.height||400)),u=document.createElement("canvas");u.width=l,u.height=c;let p=u.getContext("2d"),T=n,S=Object.fromEntries(["glow","hp","ptr","tilt","lift","fold","pos"].map(x=>[x,e[x]])),w=n.background!=="none",_={};Object.assign(e,{lift:0,fold:null,tilt:[0,0],pos:[0,0],hp:[.35,.25],ptr:[.16,-.08],glow:1}),Y();for(let x of Ft){n={...T,shine:x},xt();let G=Math.max(l/a.width,c/a.height);p.clearRect(0,0,l,c),p.drawImage(a,(l-a.width*G)/2,(c-a.height*G)/2,a.width*G,a.height*G),_[x]=w?u.toDataURL("image/jpeg",.88):u.toDataURL("image/png")}return n=T,Object.assign(e,S),xt(),z(),_}function he(){C=!0,v&&cancelAnimationFrame(v),v=0,clearTimeout(k),clearTimeout(Rt),yt&&yt.disconnect(),lt&&lt.removeEventListener&&lt.removeEventListener("change",At),Et&&Et.disconnect(),a.removeEventListener("pointerdown",Bt),a.removeEventListener("pointermove",Gt),a.removeEventListener("pointerup",Tt),a.removeEventListener("pointercancel",Tt),a.removeEventListener("pointerleave",wt),a.removeEventListener("dblclick",Xt),a.removeEventListener("webglcontextlost",Wt),a.removeEventListener("webglcontextrestored",Kt),N(s);let r=t&&t.getExtension("WEBGL_lose_context");r&&r.loseContext(),a.remove()}return{ok:!!t,canvas:a,ready:jt,set:ue,setImage:_t,stills:de,dispose:he,debug:{freeze(r){U=!!r,U&&v&&(cancelAnimationFrame(v),v=0)},step(r){return s?Ht(r):!1},render:xt,state:e,screenOf(r,l){let c=O.xf(O.mul(L,g),r[0],r[1],l??e.lift,1);return[(c[0]/c[3]*.5+.5)*A,(.5-c[1]/c[3]*.5)*R]},size:()=>s?{w:s.w,h:s.h,gw:s.gw,gh:s.gh,sdf:s.sdf}:null}}}var Oe=Object.keys(Q),Ct=Object.fromEntries(Oe.map(o=>[o.toLowerCase(),o])),Nt=class extends HTMLElement{static get observedAttributes(){return[...Object.keys(Ct),"src"]}constructor(){super(),this._s=null,this._host=null,this._pending={},this._src=void 0,this._waiters=[]}connectedCallback(){if(this._s||this._booting)return;this._booting=!0,this.style.display||(this.style.display="block"),this.style.position||(this.style.position="relative");let i=()=>{if(this._booting=!1,!this.isConnected||this._s)return;this.clientHeight<2&&(this.style.height="min(80vh, 560px)");let f=document.createElement("div");f.style.cssText="position:absolute;left:0;top:0;right:0;bottom:0;overflow:hidden",this.appendChild(f),this._host=f;let n={};for(let t of this.getAttributeNames()){let h=Ct[t];h&&(n[h]=this.getAttribute(t))}Object.assign(n,this._pending),this._pending={};let a=this._src!==void 0?this._src:this.getAttribute("src");this._s=Ut(f,n,{image:a||null,onReady:()=>this.dispatchEvent(new CustomEvent("ready"))});for(let t of this._waiters)t(this._s);this._waiters=[]};document.readyState==="complete"?setTimeout(i,0):window.addEventListener("load",()=>setTimeout(i,0),{once:!0})}disconnectedCallback(){this._s&&(this._s.dispose(),this._s=null,this._host&&this._host.remove(),this._host=null)}attributeChangedCallback(i,f,n){if(i==="src"){this.src=n;return}let a=Ct[i];a&&this.set({[a]:n})}set src(i){this._src=i||null,this._s&&this._s.setImage(this._src).catch(f=>console.warn("[peel-sticker]",f))}get src(){return this._src!==void 0?this._src:this.getAttribute("src")}set(i){this._s?this._s.set(i):Object.assign(this._pending,i)}stills(i){return(this._s?Promise.resolve(this._s):new Promise(n=>this._waiters.push(n))).then(n=>n.stills(i))}};typeof customElements<"u"&&!customElements.get("peel-sticker")&&customElements.define("peel-sticker",Nt);globalThis.MFSticker={DEFAULTS:Q,createSticker:Ut};})();

"""##

public enum PeelStickerShine: String, CaseIterable, Identifiable, Hashable {
    case white, sparkle, prism, ripple, halftone

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .white: return "White"
        case .sparkle: return "Sparkle"
        case .prism: return "Prism"
        case .ripple: return "Ripple"
        case .halftone: return "Halftone"
        }
    }
}

public let PEEL_STICKER_BAKED: [String: Any] = [
    "shine": "white",
    "shineStrength": 1,
    "shineSize": 1,
    "shineFade": 0.45,
    "fit": 0.8,
    "border": 0.042,
    "borderColor": "#ffffff",
    "smooth": 0.9,
    "curl": 0.085,
    "peelStart": 0.22,
    "peelWidth": 1.8,
    "maxAngle": 55,
    "maxPull": 1.7,
    "grabZone": 0.17,
    "grip": 1800,
    "returnSpeed": 140,
    "movable": false,
    "tilt": 8,
    "moveLift": 0.12,
    "dropIn": true,
    "backText": "MetalForge",
    "backInk": "#d6d6dc",
    "backPaper": "#f1f1f3",
    "shadow": 1,
    "shadowSoft": 1,
    "background": "solid",
    "bgLight": "#f5f5f7",
    "bgDark": "#000000",
]

private let HEAD = "<!DOCTYPE html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no\"><style>html,body{margin:0;height:100%;overflow:hidden;-webkit-user-select:none;-webkit-touch-callout:none;-webkit-tap-highlight-color:transparent}"
private let MID = "#stage{position:fixed;left:0;top:0;right:0;bottom:0;touch-action:none}</style></head><body><div id=\"stage\"></div><script>"
private let T1 = "</script><script>(function(){var s=null,pend=null,pic,loaded=false,waits=[];function post(d){var t=JSON.stringify(d);if(window.ReactNativeWebView)window.ReactNativeWebView.postMessage(t);else if(window.webkit&&window.webkit.messageHandlers&&window.webkit.messageHandlers.peelsticker)window.webkit.messageHandlers.peelsticker.postMessage(t);}var settings="
private let T2 = ",wait="
private let T3 = ";window.__mfsSet=function(v){if(s)s.set(v);else pend=Object.assign(pend||{},v);};window.__mfsPicture=function(u){pic=u||null;if(s)s.setImage(pic).catch(function(e){console.warn(e)});else if(loaded)setTimeout(boot,0);};window.__mfsStills=function(id,o){(s?Promise.resolve(s):new Promise(function(r){waits.push(r)})).then(function(k){return k.stills(o)}).then(function(r){post({id:id,stills:r})},function(e){post({id:id,error:String(e&&e.message||e)})});};function boot(){if(s||(wait&&pic===undefined))return;var v=Object.assign({},settings,pend||{});pend=null;s=MFSticker.createSticker(document.getElementById(\"stage\"),v,{image:pic||null,onReady:function(){post({ready:true})}});window.__mfs=s;waits.forEach(function(r){r(s)});waits=[];}function start(){loaded=true;setTimeout(boot,0);}if(document.readyState===\"complete\")start();else window.addEventListener(\"load\",start,{once:true});})();</script></body></html>"

private func jsonText(_ any: Any) -> String {
    guard let data = try? JSONSerialization.data(withJSONObject: any, options: [.fragmentsAllowed, .sortedKeys]),
          let text = String(data: data, encoding: .utf8) else { return "{}" }
    return text.replacingOccurrences(of: "<", with: "\\u003c")
}

private func backdrop(_ settings: [String: Any]) -> String {
    switch settings["background"] as? String {
    case "none": return "html,body{background:transparent}"
    case "notebook": return "html,body{background:#fcfaf4}"
    default:
        let light = (settings["bgLight"] as? String) ?? "#f5f5f7"
        let dark = (settings["bgDark"] as? String) ?? "#000000"
        return "html,body{background:" + light + "}@media (prefers-color-scheme:dark){html,body{background:" + dark + "}}"
    }
}

private func hexColor(_ hex: String) -> Color {
    var n: UInt64 = 0
    Scanner(string: String(hex.dropFirst())).scanHexInt64(&n)
    return Color(red: Double((n >> 16) & 255) / 255, green: Double((n >> 8) & 255) / 255, blue: Double(n & 255) / 255)
}

private func peelStickerTint(_ settings: [String: Any], dark: Bool) -> Color {
    switch settings["background"] as? String {
    case "none": return .clear
    case "notebook": return hexColor("#fcfaf4")
    default: return hexColor((settings[dark ? "bgDark" : "bgLight"] as? String) ?? (dark ? "#000000" : "#f5f5f7"))
    }
}

private func page(_ settings: [String: Any], wait: Bool) -> String {
    HEAD + backdrop(settings) + MID + RUNTIME + T1 + jsonText(settings) + T2 + (wait ? "true" : "false") + T3
}

private var pictureCache: [String: String] = [:]

private func peelStickerPicture(_ name: String) -> String? {
    if name.hasPrefix("data:image/") { return name }
    if let done = pictureCache[name] { return done }
#if canImport(UIKit)
    let path = Bundle.main.path(forResource: name, ofType: nil)
    guard let image = UIImage(named: name) ?? path.flatMap({ UIImage(contentsOfFile: $0) }) ?? UIImage(contentsOfFile: name) else { return nil }
    let info = image.cgImage?.alphaInfo ?? .none
    let clear = info == .first || info == .last || info == .premultipliedFirst || info == .premultipliedLast
    guard let data = clear ? image.pngData() : image.jpegData(compressionQuality: 0.9) else { return nil }
#else
    guard let image = NSImage(named: name) ?? Bundle.main.image(forResource: name) ?? NSImage(contentsOfFile: name),
          let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff) else { return nil }
    let clear = rep.hasAlpha
    guard let data = rep.representation(using: clear ? .png : .jpeg, properties: clear ? [:] : [.compressionFactor: 0.9]) else { return nil }
#endif
    let url = (clear ? "data:image/png;base64," : "data:image/jpeg;base64,") + data.base64EncodedString()
    pictureCache[name] = url
    return url
}

private func stillImage(_ dataURL: String) -> Image? {
    guard let comma = dataURL.firstIndex(of: ","),
          let data = Data(base64Encoded: String(dataURL[dataURL.index(after: comma)...])) else { return nil }
#if canImport(UIKit)
    guard let image = UIImage(data: data) else { return nil }
    return Image(uiImage: image)
#else
    guard let image = NSImage(data: data) else { return nil }
    return Image(nsImage: image)
#endif
}

public final class PeelStickerController: ObservableObject {
    fileprivate weak var web: WKWebView?
    private var seq = 0
    private var waiting: [Int: ([PeelStickerShine: Image]) -> Void] = [:]

    public init() {}

    public func stills(width: Int = 400, height: Int = 300, done: @escaping ([PeelStickerShine: Image]) -> Void) {
        seq += 1
        let id = seq
        waiting[id] = done
        web?.evaluateJavaScript("window.__mfsStills(" + String(id) + ",{width:" + String(width) + ",height:" + String(height) + "});", completionHandler: nil)
    }

    fileprivate func answer(_ id: Int, _ stills: [String: String]?) {
        guard let done = waiting.removeValue(forKey: id) else { return }
        var out: [PeelStickerShine: Image] = [:]
        for (k, v) in stills ?? [:] {
            if let shine = PeelStickerShine(rawValue: k), let image = stillImage(v) { out[shine] = image }
        }
        done(out)
    }
}

public struct PeelSticker: View {
    @Environment(\.colorScheme) private var colorScheme
    private let picture: String?
    private let asked: [String: Any]
    private let controller: PeelStickerController?
    private let onReady: (() -> Void)?

    public init(
        picture: String? = nil,
        shine: PeelStickerShine? = nil,
        shineStrength: Double? = nil,
        shineSize: Double? = nil,
        shineFade: Double? = nil,
        fit: Double? = nil,
        border: Double? = nil,
        borderColor: String? = nil,
        smooth: Double? = nil,
        curl: Double? = nil,
        peelStart: Double? = nil,
        peelWidth: Double? = nil,
        maxAngle: Double? = nil,
        maxPull: Double? = nil,
        grabZone: Double? = nil,
        grip: Double? = nil,
        returnSpeed: Double? = nil,
        movable: Bool? = nil,
        tilt: Double? = nil,
        moveLift: Double? = nil,
        dropIn: Bool? = nil,
        backText: String? = nil,
        backInk: String? = nil,
        backPaper: String? = nil,
        shadow: Double? = nil,
        shadowSoft: Double? = nil,
        background: String? = nil,
        bgLight: String? = nil,
        bgDark: String? = nil,
        controller: PeelStickerController? = nil,
        onReady: (() -> Void)? = nil
    ) {
        var asked: [String: Any] = [:]
        if let shine { asked["shine"] = shine.rawValue }
        if let v = shineStrength { asked["shineStrength"] = v }
        if let v = shineSize { asked["shineSize"] = v }
        if let v = shineFade { asked["shineFade"] = v }
        if let v = fit { asked["fit"] = v }
        if let v = border { asked["border"] = v }
        if let v = borderColor { asked["borderColor"] = v }
        if let v = smooth { asked["smooth"] = v }
        if let v = curl { asked["curl"] = v }
        if let v = peelStart { asked["peelStart"] = v }
        if let v = peelWidth { asked["peelWidth"] = v }
        if let v = maxAngle { asked["maxAngle"] = v }
        if let v = maxPull { asked["maxPull"] = v }
        if let v = grabZone { asked["grabZone"] = v }
        if let v = grip { asked["grip"] = v }
        if let v = returnSpeed { asked["returnSpeed"] = v }
        if let v = movable { asked["movable"] = v }
        if let v = tilt { asked["tilt"] = v }
        if let v = moveLift { asked["moveLift"] = v }
        if let v = dropIn { asked["dropIn"] = v }
        if let v = backText { asked["backText"] = v }
        if let v = backInk { asked["backInk"] = v }
        if let v = backPaper { asked["backPaper"] = v }
        if let v = shadow { asked["shadow"] = v }
        if let v = shadowSoft { asked["shadowSoft"] = v }
        if let v = background { asked["background"] = v }
        if let v = bgLight { asked["bgLight"] = v }
        if let v = bgDark { asked["bgDark"] = v }
        self.picture = picture
        self.asked = asked
        self.controller = controller
        self.onReady = onReady
    }

    public var body: some View {
        var settings = PEEL_STICKER_BAKED
        for (k, v) in asked { settings[k] = v }
        return PeelStickerWeb(settings: settings, picture: picture, controller: controller, onReady: onReady)
            .background(peelStickerTint(settings, dark: colorScheme == .dark))
    }
}

#if canImport(UIKit)
private typealias PeelStickerRepresentable = UIViewRepresentable
#else
private typealias PeelStickerRepresentable = NSViewRepresentable
#endif

private struct PeelStickerWeb: PeelStickerRepresentable {
    let settings: [String: Any]
    let picture: String?
    let controller: PeelStickerController?
    let onReady: (() -> Void)?

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var onReady: (() -> Void)?
        weak var controller: PeelStickerController?
        var lastSettings = ""
        var lastPicture: String?
        var loaded = false

        func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let text = message.body as? String,
                  let data = text.data(using: .utf8),
                  let d = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return }
            if (d["ready"] as? Bool) == true { onReady?() }
            if let id = d["id"] as? Int { controller?.answer(id, d["stills"] as? [String: String]) }
        }

        func webView(_ view: WKWebView, didFinish navigation: WKNavigation!) {
            loaded = true
            view.evaluateJavaScript("window.__mfsSet&&window.__mfsSet(" + lastSettings + ");", completionHandler: nil)
            sendPicture(view)
        }

        func sendPicture(_ view: WKWebView) {
            guard loaded, let name = lastPicture else { return }
            let url = peelStickerPicture(name)
            let payload: Any = url.map { $0 as Any } ?? NSNull()
            view.evaluateJavaScript("window.__mfsPicture(" + jsonText(payload) + ");", completionHandler: nil)
        }
    }

    func makeCoordinator() -> Coordinator {
        let c = Coordinator()
        c.onReady = onReady
        c.controller = controller
        return c
    }

    private func make(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "peelsticker")
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
#if canImport(UIKit)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        view.scrollView.isScrollEnabled = false
        view.scrollView.bounces = false
        view.scrollView.contentInsetAdjustmentBehavior = .never
#else
        view.setValue(false, forKey: "drawsBackground")
#endif
        controller?.web = view
        context.coordinator.lastSettings = jsonText(settings)
        context.coordinator.lastPicture = picture
        view.loadHTMLString(page(settings, wait: picture != nil), baseURL: URL(string: "https://localhost/"))
        return view
    }

    private func sync(_ view: WKWebView, context: Context) {
        let c = context.coordinator
        c.onReady = onReady
        c.controller = controller
        controller?.web = view
        let next = jsonText(settings)
        if next != c.lastSettings {
            c.lastSettings = next
            if c.loaded { view.evaluateJavaScript("window.__mfsSet&&window.__mfsSet(" + next + ");", completionHandler: nil) }
        }
        if picture != c.lastPicture {
            c.lastPicture = picture
            if picture == nil {
                if c.loaded { view.evaluateJavaScript("window.__mfsPicture(null);", completionHandler: nil) }
            } else {
                c.sendPicture(view)
            }
        }
    }

#if canImport(UIKit)
    func makeUIView(context: Context) -> WKWebView { make(context: context) }
    func updateUIView(_ view: WKWebView, context: Context) { sync(view, context: context) }
#else
    func makeNSView(context: Context) -> WKWebView { make(context: context) }
    func updateNSView(_ view: WKWebView, context: Context) { sync(view, context: context) }
#endif
}

#Preview {
    PeelSticker(shine: .prism)
        .ignoresSafeArea()
}
