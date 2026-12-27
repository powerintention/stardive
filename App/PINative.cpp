#include "PINative.h"
#include "llama.h"
#include "mtmd-helper.h"
#include "whisper.h"
#include <vector>
#include <string>
#include <mutex>
#include <memory>
#include <cstdio>

static std::mutex speechLock, intentLock;
static whisper_context *voice = nullptr;
static std::string voicePath;
static bool voiceGPU = false;
static bool prepare(const char *path, bool gpu) {
    if(voice && voicePath == path && voiceGPU == gpu) return true;
    if(voice) whisper_free(voice);
    voice = nullptr;
    auto params = whisper_context_default_params();
    params.use_gpu = gpu;
    voice = whisper_init_from_file_with_params(path,params);
    if(!voice) return false;
    voicePath = path;
    voiceGPU = gpu;
    return true;
}
int pi_prepare_voice(const char *path,int gpu) try {
    std::lock_guard<std::mutex> guard(speechLock);
    if(gpu && prepare(path,true)) return 2;
    return prepare(path,false) ? 1 : 0;
} catch(...) {return 0;}
void pi_release_voice() {
    std::lock_guard<std::mutex> guard(speechLock);
    if(voice) whisper_free(voice);
    voice = nullptr;
}
int pi_speech_prompt(const char *path,const char *language,const int16_t *audio,int count,char *output,int capacity,const char *hint) try {
    std::lock_guard<std::mutex> guard(speechLock);
    if(!prepare(path,voiceGPU)) return 1;
    std::vector<float> samples(count);
    for(int i=0;i<count;++i) samples[i]=audio[i]/32768.f;
    auto p = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
    p.n_threads=3; p.no_context=true; p.single_segment=true; p.no_timestamps=true;
    p.language=language; p.translate=false; p.print_progress=false; p.print_realtime=false;
    if(hint && *hint) p.initial_prompt=hint;
    p.temperature_inc=0; p.suppress_nst=true;
    if(whisper_full(voice,p,samples.data(),count)!=0) {
        if(!voiceGPU || !prepare(path,false) || whisper_full(voice,p,samples.data(),count)!=0) return 2;
    }
    std::string result;
    for(int i=0;i<whisper_full_n_segments(voice);++i) result+=whisper_full_get_segment_text(voice,i);
    if(result.size()>=capacity) return 3;
    snprintf(output,capacity,"%s",result.c_str()); return 0;
} catch(...) {return 9;}

static void initBackend(){
    static std::once_flag once;
    std::call_once(once,[]{llama_backend_init();});
}
static void evict69();
static int pi_decode(bool plan,const char *path,const char *projector,const char *text,const uint8_t *image,int length,char *output,int capacity) try {
    std::lock_guard<std::mutex> guard(intentLock);
    evict69();
    initBackend();
    auto mp=llama_model_default_params(); mp.n_gpu_layers=0; mp.use_mmap=true;
    std::unique_ptr<llama_model,decltype(&llama_model_free)> model(llama_model_load_from_file(path,mp),llama_model_free);
    if(!model || !llama_model_has_decoder(model.get()) || llama_model_has_encoder(model.get())) return 1;
    auto cp=llama_context_default_params();
    cp.n_ctx=2048; cp.n_batch=512; cp.n_threads=3; cp.n_threads_batch=3;
    std::unique_ptr<llama_context,decltype(&llama_free)> ctx(llama_init_from_model(model.get(),cp),llama_free);
    if(!ctx) return 2;
    auto vocab=llama_model_get_vocab(model.get());
    std::string user=length ? std::string(mtmd_default_marker())+"\n"+text : text;
    llama_chat_message msg{"user",user.c_str()};
    auto tmpl=llama_model_chat_template(model.get(),nullptr);
    std::vector<char> buf(16384);
    int n=llama_chat_apply_template(tmpl,&msg,1,true,buf.data(),buf.size());
    if(n<=0 || n>=buf.size()) return 3;
    std::string prompt(buf.data(),n);
    if(length) {
        auto vp=mtmd_context_params_default(); vp.use_gpu=false; vp.n_threads=3; vp.warmup=false;
        std::unique_ptr<mtmd_context,decltype(&mtmd_free)> vision(mtmd_init_from_file(projector,model.get(),vp),mtmd_free);
        if(!vision || !mtmd_support_vision(vision.get())) return 4;
        std::unique_ptr<mtmd_bitmap,decltype(&mtmd_bitmap_free)> bitmap(mtmd_helper_bitmap_init_from_buf(vision.get(),image,length),mtmd_bitmap_free);
        if(!bitmap) return 5;
        const mtmd_bitmap *img=bitmap.get();
        mtmd_input_text input{prompt.c_str(),true,true};
        std::unique_ptr<mtmd_input_chunks,decltype(&mtmd_input_chunks_free)> chunks(mtmd_input_chunks_init(),mtmd_input_chunks_free);
        if(!chunks || mtmd_tokenize(vision.get(),chunks.get(),&input,&img,1)!=0 || mtmd_helper_get_n_tokens(chunks.get())>1950) return 6;
        llama_pos past=0;
        if(mtmd_helper_eval_chunks(vision.get(),ctx.get(),chunks.get(),0,0,512,true,&past)) return 7;
    } else {
        std::vector<llama_token> ids(512);
        int size=llama_tokenize(vocab,prompt.data(),prompt.size(),ids.data(),ids.size(),true,true);
        if(size<=0 || size>512) return 6;
        if(llama_decode(ctx.get(),llama_batch_get_one(ids.data(),size))) return 7;
    }
    auto chain=llama_sampler_chain_init(llama_sampler_chain_default_params());
    std::unique_ptr<llama_sampler,decltype(&llama_sampler_free)> sampler(chain,llama_sampler_free);
    auto grammar=llama_sampler_init_grammar(vocab,plan ? R"(root ::= ([0-9] | "down" | "up" | "unknown") " " ("0." [0-9] [0-9] | "1.00")
)" : R"(root ::= ("expand" | "play" | "pause" | "down" | "up" | "unknown") " " ("0." [0-9] [0-9] | "1.00")
)","root");
    if(!grammar) return 8;
    llama_sampler_chain_add(chain,grammar);
    llama_sampler_chain_add(chain,llama_sampler_init_greedy());
    std::string answer;
    for(int i=0;i<24;i++) {
        llama_token token=llama_sampler_sample(chain,ctx.get(),-1);
        if(llama_vocab_is_eog(vocab,token)) break;
        char piece[128]; int k=llama_token_to_piece(vocab,token,piece,sizeof(piece),0,false);
        if(k<0) return 8;
        answer.append(piece,k);
        if(llama_decode(ctx.get(),llama_batch_get_one(&token,1))) return 7;
    }
    if(answer.empty() || answer.size()>=capacity) return 8;
    snprintf(output,capacity,"%s",answer.c_str()); return 0;
} catch(...) {return 9;}

int pi_speech(const char *path,const char *language,const int16_t *audio,int count,char *output,int capacity) {
    return pi_speech_prompt(path,language,audio,count,output,capacity,nullptr);
}

int pi_intent(const char *path,const char *projector,const char *text,const uint8_t *image,int length,char *output,int capacity) {
    return pi_decode(false,path,projector,text,image,length,output,capacity);
}
int pi_plan(const char *path,const char *text,char *output,int capacity) {
    return pi_decode(true,path,"",text,nullptr,0,output,capacity);
}

#include <atomic>
#include <chrono>
// Optional, explicitly requested warm vision pair. Never retains the image, tokens or KV state.
struct VisualPair69 {
    std::string path,projection;
    std::unique_ptr<llama_model,decltype(&llama_model_free)> model{nullptr,llama_model_free};
    std::unique_ptr<mtmd_context,decltype(&mtmd_free)> vision{nullptr,mtmd_free};
};
static std::unique_ptr<VisualPair69> loaded69;
static void evict69(){ loaded69.reset(); } // intentLock must be held
void pi_release69(void) {
    std::lock_guard<std::mutex> hold(intentLock);
    evict69();
}
int pi_vision69(const char *path,const char *projector,const char *text,const uint8_t *image,
                int length,char *output,int capacity,uint64_t epoch,int keep,int *warm) try {
    if(!path || !projector || !text || !image || length<1 || length>2097152 || !output || capacity<16 || !warm) return 9;
    output[0]=0; *warm=0;
    std::unique_lock<std::mutex> hold(intentLock,std::try_to_lock);
    if(!hold) return 11;
    auto end=std::chrono::steady_clock::now()+std::chrono::seconds(90);
    auto stop=[&](){return epoch!=pi_dialog_epoch() || std::chrono::steady_clock::now()>=end;};
    if(stop())return 10;
    initBackend();
    std::unique_ptr<VisualPair69> pair;
    if(keep && loaded69 && loaded69->path==path && loaded69->projection==projector) {
        pair=std::move(loaded69);*warm=1;
    } else {
        evict69();
        pair=std::make_unique<VisualPair69>();
        pair->path=path;pair->projection=projector;
        auto mp=llama_model_default_params();mp.n_gpu_layers=0;mp.use_mmap=true;
        pair->model.reset(llama_model_load_from_file(path,mp));
        if(!pair->model || !llama_model_has_decoder(pair->model.get()) || llama_model_has_encoder(pair->model.get()))return 1;
        if(stop())return 10;
        auto vp=mtmd_context_params_default();vp.use_gpu=false;vp.n_threads=3;vp.warmup=false;
        pair->vision.reset(mtmd_init_from_file(projector,pair->model.get(),vp));
        if(!pair->vision || !mtmd_support_vision(pair->vision.get()))return 4;
    }
    if(stop())return 10;
    auto *model=pair->model.get();auto *vision=pair->vision.get();
    auto cp=llama_context_default_params();
    cp.n_ctx=2048;cp.n_batch=512;cp.n_threads=3;cp.n_threads_batch=3;
    std::unique_ptr<llama_context,decltype(&llama_free)> ctx(llama_init_from_model(model,cp),llama_free);
    if(!ctx)return 2;
    std::string content=std::string(mtmd_default_marker())+"\n"+text;
    llama_chat_message msg{"user",content.c_str()};
    auto tmpl=llama_model_chat_template(model,nullptr);
    std::vector<char> buf(20000);
    int n=llama_chat_apply_template(tmpl,&msg,1,true,buf.data(),buf.size());
    if(n<=0 || n>=int(buf.size()))return 3;
    std::string prompt(buf.data(),n);
    std::unique_ptr<mtmd_bitmap,decltype(&mtmd_bitmap_free)> bitmap(mtmd_helper_bitmap_init_from_buf(vision,image,length),mtmd_bitmap_free);
    if(!bitmap)return 5;
    const mtmd_bitmap *img=bitmap.get();
    mtmd_input_text input{prompt.c_str(),true,true};
    std::unique_ptr<mtmd_input_chunks,decltype(&mtmd_input_chunks_free)> chunks(mtmd_input_chunks_init(),mtmd_input_chunks_free);
    if(!chunks || mtmd_tokenize(vision,chunks.get(),&input,&img,1)!=0 || mtmd_helper_get_n_tokens(chunks.get())>1840)return 6;
    if(stop())return 10;
    llama_pos past=0;
    if(mtmd_helper_eval_chunks(vision,ctx.get(),chunks.get(),0,0,512,true,&past))return 7;
    const auto *vocab=llama_model_get_vocab(model);
    std::unique_ptr<llama_sampler,decltype(&llama_sampler_free)> sampler(llama_sampler_init_greedy(),llama_sampler_free);
    if(!sampler)return 8;
    std::string answer;
    bool complete=false;
    for(int i=0;i<176;++i){
        if(stop())return 10;
        llama_token token=llama_sampler_sample(sampler.get(),ctx.get(),-1);
        if(llama_vocab_is_eog(vocab,token)){complete=true;break;}
        char piece[1024];int k=llama_token_to_piece(vocab,token,piece,sizeof(piece),0,false);
        if(k<0 || answer.size()+size_t(k)>=size_t(capacity))return 8;
        answer.append(piece,k);
        if(llama_decode(ctx.get(),llama_batch_get_one(&token,1)))return 7;
    }
    if(stop())return 10;
    if(answer.empty())return 8;
    snprintf(output,capacity,"%s",answer.c_str());
    if(keep)loaded69=std::move(pair);
    return complete?0:12;
} catch(...) {return 9;}

static std::atomic<uint64_t> dialogueEpoch{0};
uint64_t pi_dialog_epoch(void){return dialogueEpoch.load();}
void pi_dialog_cancel(void){++dialogueEpoch;}
int pi_dialog(const char *path,const char *text,char *output,int capacity,uint64_t epoch,int limit) try {
    if(!path || !text || !output || capacity<2 || limit<1 || limit>320)return 9;
    output[0]=0;
    using Clock=std::chrono::steady_clock;
    const auto deadline=Clock::now()+std::chrono::seconds(120);
    auto stopped=[&](){return epoch!=pi_dialog_epoch() || Clock::now()>deadline;};
    std::unique_lock<std::mutex> lock(intentLock,std::try_to_lock);
    if(!lock)return 11;
    evict69();
    if(stopped())return 10;
    initBackend();
    auto mp=llama_model_default_params();mp.n_gpu_layers=0;mp.use_mmap=true;
    std::unique_ptr<llama_model,decltype(&llama_model_free)> model(llama_model_load_from_file(path,mp),llama_model_free);
    if(!model || !llama_model_has_decoder(model.get()) || llama_model_has_encoder(model.get()))return 1;
    if(stopped())return 10;
    const auto vocab=llama_model_get_vocab(model.get());
    llama_chat_message msg{"user",text};
    std::vector<char> buf(20000);
    auto tmpl=llama_model_chat_template(model.get(),nullptr);
    int n=llama_chat_apply_template(tmpl,&msg,1,true,buf.data(),buf.size());
    if(n<=0 || n>=int(buf.size()))return 3;
    std::vector<llama_token> ids(2048);
    int count=llama_tokenize(vocab,buf.data(),n,ids.data(),ids.size(),true,true);
    if(count<=0 || count+limit>2048)return 6;
    auto cp=llama_context_default_params();
    cp.n_ctx=2048;cp.n_batch=256;cp.n_threads=3;cp.n_threads_batch=3;
    std::unique_ptr<llama_context,decltype(&llama_free)> ctx(llama_init_from_model(model.get(),cp),llama_free);
    if(!ctx)return 2;
    for(int pos=0;pos<count;pos+=256){
        if(stopped())return 10;
        int batch=count-pos>256?256:count-pos;
        if(llama_decode(ctx.get(),llama_batch_get_one(ids.data()+pos,batch)))return 7;
    }
    std::unique_ptr<llama_sampler,decltype(&llama_sampler_free)> sampler(llama_sampler_init_greedy(),llama_sampler_free);
    if(!sampler)return 8;
    std::string answer;
    bool complete=false;
    for(int i=0;i<limit;++i){
        if(stopped())return 10;
        llama_token token=llama_sampler_sample(sampler.get(),ctx.get(),-1);
        if(llama_vocab_is_eog(vocab,token)){complete=true;break;}
        char piece[1024];int k=llama_token_to_piece(vocab,token,piece,sizeof(piece),0,false);
        if(k<0 || answer.size()+k>=size_t(capacity))return 8;
        answer.append(piece,k);
        if(llama_decode(ctx.get(),llama_batch_get_one(&token,1)))return 7;
    }
    if(answer.empty() || stopped())return stopped()?10:8;
    snprintf(output,capacity,"%s",answer.c_str());return complete?0:12;
} catch(...) {return 9;}
