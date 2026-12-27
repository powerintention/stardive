#include "PINative.h"
#include <iostream>
#include <vector>
#include <chrono>
#include <fstream>
#include <iterator>
#include <string>
#include <algorithm>
int main(int argc,char **argv){
 if(argc!=3)return 1;
 using clock=std::chrono::steady_clock;
 const auto begin=clock::now();
 auto path=argv[1],proj=argv[2];
 const auto epoch=pi_dialog_epoch(),ticket=pi_pin72(path,epoch);
 if(!ticket || pi_pin72(path,epoch))return 2;
 char out[8192]={};
 int errors=0,correct=0;
 auto report=[&](const char *name,int rc,int warm){
   std::string answer=out;
   std::replace(answer.begin(),answer.end(),'\n',' ');
   std::cout<<"PI72 "<<name<<" rc="<<rc<<" warm="<<warm<<" loads="<<pi_loads72()<<" hits="<<pi_hits72()<<" wall_ms="<<std::chrono::duration_cast<std::chrono::milliseconds>(clock::now()-begin).count()<<" answer="<<answer.substr(0,200)<<std::endl;
   if(rc!=0 || answer.empty())++errors;
   return answer;
 };
 report("language",pi_dialog(path,"Name the color of a ripe banana in one English word.",out,sizeof(out),epoch,64),0);
 for(auto n:{"a.png","b.png"}){
    std::ifstream in(n,std::ios::binary);
    std::vector<uint8_t> bytes((std::istreambuf_iterator<char>(in)),std::istreambuf_iterator<char>());
    int warm=0;
    int rc=pi_vision69(path,proj,"What color is the circle? Answer in one English word.",bytes.data(),bytes.size(),out,sizeof(out),epoch,1,&warm);
    auto s=report(n,rc,warm);
    std::transform(s.begin(),s.end(),s.begin(),[](unsigned char c){return std::tolower(c);});
    if(s.find(n[0]=='a'?"red":"blue")!=std::string::npos && s.find(n[0]=='a'?"blue":"red")==std::string::npos)++correct;
 }
 report("plan",pi_plan(path,"Choose the visible label 2. Output its number then confidence.",out,sizeof(out)),0);
 report("intent",pi_intent(path,"","Pause the video.",nullptr,0,out,sizeof(out)),0);
 report("language2",pi_dialog(path,"Name the capital of Italy. One word.",out,sizeof(out),epoch,64),0);
 bool isolated=pi_dialog("other-model","No switch",out,sizeof(out),epoch,10)==11;
 pi_dialog_cancel();
 bool cancelled=pi_dialog(path,"Interrupted",out,sizeof(out),epoch,10)==10;
 pi_unpin72(ticket);
 std::cout<<"PI72 measured color="<<correct<<"/2 isolated="<<isolated<<" cancelled="<<cancelled<<" errors="<<errors<<std::endl;
 return (!isolated||!cancelled||errors||pi_loads72()!=1||pi_hits72()!=5)?3:0;
}
