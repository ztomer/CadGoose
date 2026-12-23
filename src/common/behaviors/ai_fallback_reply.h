#ifndef AI_FALLBACK_REPLY_H
#define AI_FALLBACK_REPLY_H

#import <Foundation/Foundation.h>

// The canned chat reply shown when neither the LLM nor an MCP command answered.

// The reply chosen by a keyword of the message (or by its being empty); nil
// when none matches.
NSString* AIFallbackKeywordReply(NSString* message, NSString* gooseName);

// The keyword reply, else one of the general lines at random.
NSString* AIFallbackReply(NSString* message, NSString* gooseName);

#endif
