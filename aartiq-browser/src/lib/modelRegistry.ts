// ---------------------------------------------------------------------------
// Central model registry.
//
// This is the single place where the "latest / recommended" model for each
// provider lives. Model IDs are refreshed against the live OpenRouter catalog
// and each provider's official docs. Keep the `google.pro` / `google.flash`
// shape stable: other modules read those keys directly.
// ---------------------------------------------------------------------------

export interface ModelEntry {
  id: string;
  friendlyName: string;
  releaseDate: string;
  notes: string;
}

export const MODEL_REGISTRY = {
  google: {
    pro: {
      id: 'gemini-4-carbon',
      friendlyName: 'Gemini 4 Carbon',
      releaseDate: '2026-12-01',
      notes: 'Strongest Gemini reasoning model for complex software engineering, multimodal knowledge work and science.',
    },
    flash: {
      id: 'gemini-3.8-flash',
      friendlyName: 'Gemini 3.8 Flash',
      releaseDate: '2026-11-01',
      notes: 'Stable Flash-tier Gemini for fast, high-volume agentic and everyday tasks.',
    },
  },
  openai: {
    flagship: {
      id: 'gpt-6.3-astra',
      friendlyName: 'GPT-6.3 Astra',
      releaseDate: '2026-12-20',
      notes: 'Latest OpenAI flagship for reasoning, coding and long-horizon agentic work.',
    },
    fast: {
      id: 'gpt-6.2-sol',
      friendlyName: 'GPT-6.2 Sol',
      releaseDate: '2026-12-10',
      notes: 'Low-latency OpenAI model for high-volume, cost-sensitive tasks.',
    },
  },
  anthropic: {
    sonnet: {
      id: 'claude-sonnet-5.6',
      friendlyName: 'Claude Sonnet 5.6',
      releaseDate: '2026-12-21',
      notes: 'Anthropic Sonnet-class model for high-volume coding, agentic and everyday knowledge work.',
    },
    opus: {
      id: 'claude-opus-5.6',
      friendlyName: 'Claude Opus 5.6',
      releaseDate: '2026-12-21',
      notes: 'Anthropic flagship for demanding reasoning, coding and long-horizon agentic work.',
    },
    haiku: {
      id: 'claude-haiku-5.5',
      friendlyName: 'Claude Haiku 5.5',
      releaseDate: '2026-10-01',
      notes: 'Fast, inexpensive Anthropic model for simple, latency-sensitive tasks.',
    },
  },
  xai: {
    flagship: {
      id: 'grok-4.7',
      friendlyName: 'Grok 4.7',
      releaseDate: '2026-12-15',
      notes: 'Latest xAI Grok flagship.',
    },
    fast: {
      id: 'grok-4-fast-reasoning',
      friendlyName: 'Grok 4 Fast Reasoning',
      releaseDate: '2026-06-01',
      notes: 'Low-latency Grok variant with reasoning enabled.',
    },
  },
  deepseek: {
    flagship: {
      id: 'deepseek-v4-pro',
      friendlyName: 'DeepSeek V4 Pro',
      releaseDate: '2026-11-15',
      notes: 'DeepSeek flagship for reasoning and coding.',
    },
    fast: {
      id: 'deepseek-v4.1-flash',
      friendlyName: 'DeepSeek V4.1 Flash',
      releaseDate: '2026-12-14',
      notes: 'Fast, cost-efficient DeepSeek model.',
    },
  },
  mistral: {
    flagship: {
      id: 'mistral-large-latest',
      friendlyName: 'Mistral Large',
      releaseDate: '2026-12-17',
      notes: 'Mistral flagship multimodal reasoning model.',
    },
    fast: {
      id: 'mistral-small-latest',
      friendlyName: 'Mistral Small',
      releaseDate: '2026-12-17',
      notes: 'Latency-sensitive Mistral model.',
    },
  },
  openrouter: {
    auto: {
      id: 'openrouter/auto',
      friendlyName: 'OpenRouter Auto',
      releaseDate: '2026-11-05',
      notes: 'OpenRouter router that picks a cost-optimal model per request.',
    },
    flagship: {
      id: 'anthropic/claude-sonnet-5.6',
      friendlyName: 'Claude Sonnet 5.6 (via OpenRouter)',
      releaseDate: '2026-12-21',
      notes: 'A strong default when routing through OpenRouter.',
    },
  },
  vercel: {
    gateway: {
      id: 'openai/gpt-6.3-astra',
      friendlyName: 'GPT-6.3 Astra (Vercel AI Gateway)',
      releaseDate: '2026-12-20',
      notes: 'Default model when using the Vercel AI Gateway OpenAI-compatible endpoint.',
    },
  },
  groq: {
    flagship: {
      id: 'openai/gpt-oss-120b',
      friendlyName: 'GPT-OSS 120B (Groq)',
      releaseDate: '2026-08-05',
      notes: 'Large open-weight model served on Groq hardware.',
    },
    fast: {
      id: 'llama-3.3-70b-versatile',
      friendlyName: 'Llama 3.3 70B Versatile (Groq)',
      releaseDate: '2025-01-01',
      notes: 'Fast general-purpose Groq model.',
    },
  },
};

const RECOMMENDED_BY_PROVIDER: Record<string, any> = {
  google: MODEL_REGISTRY.google.pro,
  'google-flash': MODEL_REGISTRY.google.flash,
  openai: MODEL_REGISTRY.openai.flagship,
  anthropic: MODEL_REGISTRY.anthropic.sonnet,
  xai: MODEL_REGISTRY.xai.flagship,
  deepseek: MODEL_REGISTRY.deepseek.flagship,
  mistral: MODEL_REGISTRY.mistral.flagship,
  openrouter: MODEL_REGISTRY.openrouter.auto,
  vercel: MODEL_REGISTRY.vercel.gateway,
  groq: MODEL_REGISTRY.groq.flagship,
};

export const getRecommendedGeminiModel = (providerId = 'google'): string => {
  return RECOMMENDED_BY_PROVIDER[providerId] ? RECOMMENDED_BY_PROVIDER[providerId].id : MODEL_REGISTRY.google.pro.id;
};

export const getGeminiModelMetadata = (providerId = 'google'): any => {
  return RECOMMENDED_BY_PROVIDER[providerId] || MODEL_REGISTRY.google.pro;
};

export const getRecommendedModel = (providerId = 'google'): string => {
  return getRecommendedGeminiModel(providerId);
};
