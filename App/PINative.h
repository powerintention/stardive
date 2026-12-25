#pragma once
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
int pi_plan(const char *path,const char *text,char *output,int capacity);
int pi_intent(const char *path,const char *projector,const char *text,const uint8_t *image,int length,char *output,int capacity);
int pi_prepare_voice(const char *path,int gpu);
int pi_speech_prompt(const char *path,const char *language,const int16_t *audio,int count,char *output,int capacity,const char *hint);
int pi_speech(const char *path,const char *language,const int16_t *audio,int count,char *output,int capacity);
void pi_release_voice(void);
#ifdef __cplusplus
}
#endif
