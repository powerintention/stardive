#pragma once
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
// Added for the optional, read-only local image question path.
int pi_vision69(const char *path,const char *projector,const char *text,const uint8_t *image,int length,char *output,int capacity,uint64_t epoch,int keep,int *warm);
void pi_release69(void);
// A generation-bound lease. No context or generated tokens are shared.
uint64_t pi_pin72(const char *path,uint64_t epoch);
void pi_unpin72(uint64_t ticket);
uint64_t pi_loads72(void);
uint64_t pi_hits72(void);
uint64_t pi_dialog_epoch(void);
void pi_dialog_cancel(void);
int pi_dialog(const char *path,const char *text,char *output,int capacity,uint64_t epoch,int limit);
int pi_plan(const char *path,const char *text,char *output,int capacity);
int pi_intent(const char *path,const char *projector,const char *text,const uint8_t *image,int length,char *output,int capacity);
int pi_prepare_voice(const char *path,int gpu);
int pi_speech_prompt(const char *path,const char *language,const int16_t *audio,int count,char *output,int capacity,const char *hint);
int pi_speech(const char *path,const char *language,const int16_t *audio,int count,char *output,int capacity);
void pi_release_voice(void);
#ifdef __cplusplus
}
#endif
