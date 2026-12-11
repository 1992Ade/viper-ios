#include "ViperBridge.h"
#include "ViPERParams.h"
#include <cmath>
#include <cstdio>
#include <cstring>
#include <vector>
using namespace viper::params;
static std::vector<uint8_t> enc(uint32_t type,int32_t idx,uint32_t cnt,const void*d,size_t n){
  std::vector<uint8_t> v(12+n); memcpy(&v[0],&type,4); memcpy(&v[4],&idx,4); memcpy(&v[8],&cnt,4); if(n) memcpy(&v[12],d,n); return v;}
static int setB(ViperBridge*b,int p,bool x){uint8_t u=x; auto v=enc(1,-1,1,&u,1); return viper_bridge_set_param(b,p,v.data(),v.size());}
static int setI(ViperBridge*b,int p,int32_t x){auto v=enc(2,-1,1,&x,4); return viper_bridge_set_param(b,p,v.data(),v.size());}
static int setF(ViperBridge*b,int p,float x){auto v=enc(3,-1,1,&x,4); return viper_bridge_set_param(b,p,v.data(),v.size());}
static double run(ViperBridge*b, int mode){
  const uint32_t N=512; double t=0,e=0; std::vector<float> L(N),R(N),I(N*2); std::vector<int16_t> S(N*2);
  for(int blk=0;blk<200;blk++){
    for(uint32_t i=0;i<N;i++){float s=0.2f*sinf(2*M_PI*50*t)+0.2f*sinf(2*M_PI*5000*t); t+=1.0/48000; L[i]=R[i]=s; I[2*i]=I[2*i+1]=s; S[2*i]=S[2*i+1]=(int16_t)(s*32767);}
    if(mode==0){viper_bridge_process_f32_interleaved(b,I.data(),N); for(float x:I)e+=x*x;}
    else if(mode==1){viper_bridge_process_f32_planar(b,L.data(),R.data(),N); for(uint32_t i=0;i<N;i++)e+=L[i]*L[i]+R[i]*R[i];}
    else {viper_bridge_process_s16_interleaved(b,S.data(),N); for(auto x:S){double f=x/32767.0;e+=f*f;}}
  }
  return sqrt(e/(512*2*200));
}
int main(){
  int fails=0;
  for(int mode=0;mode<3;mode++){
    ViperBridge*b=viper_bridge_create();
    double off=run(b,mode); // not configured/enabled -> passthrough
    viper_bridge_configure(b,48000,2); viper_bridge_set_enabled(b,true);
    int r=setB(b,kParamBassEnable,true)|setI(b,kParamBassMode,0)|setI(b,kParamBassFrequency,60)|setF(b,kParamBassGain,4.0f)
         |setB(b,kParamClarityEnable,true)|setI(b,kParamClarityMode,0)|setF(b,kParamClarityGain,2.0f);
    double on=run(b,mode);
    uint8_t bad[3]={1,2,3}; int rb=viper_bridge_set_param(b,kParamBassGain,bad,3);
    uint32_t sr=0; viper_bridge_get_param(b,VIPER_GET_SAMPLING_RATE,&sr,4);
    char arch[16]={0}; viper_bridge_get_param(b,VIPER_GET_ARCHITECTURE,arch,15);
    printf("mode=%d set=%d bad=%d off_rms=%.4f on_rms=%.4f sr=%u arch=%s\n",mode,r,rb,off,on,sr,arch);
    if(r!=0||rb==0||fabs(off-0.2)>0.002||on<0.3||sr!=48000) fails++;
    viper_bridge_destroy(b);
  }
  printf(fails?"FAIL\n":"PASS\n"); return fails;
}
