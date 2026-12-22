const PROVIDER_LABELS = {
  google: 'Google Gemini',
  'google-flash': 'Google Gemini Flash',
  openai: 'OpenAI',
  anthropic: 'Anthropic Claude',
  groq: 'Groq',
  xai: 'xAI Grok',
  openrouter: 'OpenRouter',
  deepseek: 'DeepSeek',
  mistral: 'Mistral AI',
  vercel: 'Vercel AI Gateway',
  lmstudio: 'LM Studio (Local)',
};

const PROVIDER_DOCS = {
  google: 'https://ai.google.dev/models/gemini',
  'google-flash': 'https://ai.google.dev/models/gemini',
  openai: 'https://platform.openai.com/docs/models',
  anthropic: 'https://docs.anthropic.com/en/docs/about-claude/models',
  groq: 'https://console.groq.com/docs/api-reference',
  xai: 'https://docs.x.ai/docs/api-reference',
  openrouter: 'https://openrouter.ai/docs',
  deepseek: 'https://api-docs.deepseek.com/quick_start/pricing',
  mistral: 'https://docs.mistral.ai/getting-started/models/models_overview/',
  vercel: 'https://vercel.com/docs/ai-gateway',
  lmstudio: 'https://lmstudio.ai/docs/app/api/endpoints/openai',
};

const PROVIDER_API_KEY_STORE_KEYS = {
  google: 'gemini_api_key',
  'google-flash': 'gemini_api_key',
  openai: 'openai_api_key',
  anthropic: 'anthropic_api_key',
  groq: 'groq_api_key',
  xai: 'xai_api_key',
  openrouter: 'openrouter_api_key',
  deepseek: 'deepseek_api_key',
  mistral: 'mistral_api_key',
  vercel: 'vercel_gateway_api_key',
};

const PROVIDER_MODEL_STORE_KEYS = {
  google: 'gemini_model',
  'google-flash': 'gemini_flash_model',
  openai: 'openai_model',
  anthropic: 'anthropic_model',
  groq: 'groq_model',
  xai: 'xai_model',
  openrouter: 'openrouter_model',
  deepseek: 'deepseek_model',
  mistral: 'mistral_model',
  vercel: 'vercel_gateway_model',
  lmstudio: 'lmstudio_model',
};

// Fallbacks are used until the live catalog is fetched. IDs track the current
// OpenRouter catalog / provider docs (December 2026).
const PROVIDER_FALLBACK_MODELS = {
  google: 'gemini-4-carbon',
  'google-flash': 'gemini-3.8-flash',
  openai: 'gpt-6.3-astra',
  anthropic: 'claude-sonnet-5.6',
  groq: 'openai/gpt-oss-120b',
  xai: 'grok-4.7',
  openrouter: 'openrouter/auto',
  deepseek: 'deepseek-v4.1-flash',
  mistral: 'mistral-large-latest',
  vercel: 'openai/gpt-6.3-astra',
  lmstudio: 'local-model',
};

const PROVIDER_PRIORITY = {
  google: [
    'gemini-4-carbon',
    'gemini-4-neon',
    'gemini-helium',
    'gemini-4-hydrogen',
    'gemini-3.8-flash',
    'gemini-3.6-flash',
  ],
  'google-flash': [
    'gemini-helium',
    'gemini-3.8-flash',
    'gemini-3.6-flash',
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
  ],
  openai: [
    'gpt-6.3-astra',
    'gpt-6.2-astra-pro',
    'gpt-6.2-astra',
    'gpt-6.2-sol-pro',
    'gpt-6.2-sol',
    'gpt-6.1-terra',
    'gpt-6-luna-pro',
  ],
  anthropic: [
    'claude-opus-5.6',
    'claude-sonnet-5.6',
    'claude-fable-5.2',
    'claude-mythos-5.2',
    'claude-haiku-5.5',
    'claude-sonnet-5.5',
    'claude-opus-5.5',
  ],
  groq: [
    'openai/gpt-oss-120b',
    'openai/gpt-oss-20b',
    'moonshotai/kimi-k2',
    'llama-3.3-70b-versatile',
    'llama-3.1-8b-instant',
    'gemma2-9b-it',
  ],
  xai: [
    'grok-4.7',
    'grok-4.6',
    'grok-4.5',
    'grok-4.3',
    'grok-4.20',
    'grok-4-fast-reasoning',
    'grok-4',
  ],
  openrouter: [
    'openrouter/auto',
    'anthropic/claude-sonnet-5.6',
    'openai/gpt-6.3-astra',
    'google/gemini-4-carbon',
    'x-ai/grok-4.7',
    'deepseek/deepseek-v4.1-flash',
    'meta/muse-glimmer-1.5',
  ],
  deepseek: [
    'deepseek-v4-pro',
    'deepseek-v4.1-flash',
    'deepseek-v4-flash',
    'deepseek-v3.2',
    'deepseek-chat',
  ],
  mistral: [
    'mistral-large-latest',
    'mistral-medium-latest',
    'mistral-small-latest',
    'codestral-latest',
    'ministral-8b-latest',
    'mistral-5-flash',
    'mistral-5-nano',
  ],
  vercel: [
    'openai/gpt-6.3-astra',
    'anthropic/claude-sonnet-5.6',
    'google/gemini-4-carbon',
    'xai/grok-4.7',
    'deepseek/deepseek-v4.1-flash',
    'openrouter/auto',
  ],
  lmstudio: [
    'meta/muse-glimmer-1.5',
    'qwen/qwen3.8-27b',
    'deepseek/deepseek-v4.1-flash',
    'google/gemma',
    'mistralai/mistral-small',
  ],
};

const CATALOG_TTL_MS = 1000 * 60 * 60 * 6;

const isTextModelCandidate = (providerId, modelId = '') => {
  const id = `${modelId}`.toLowerCase();
  if (!id) return false;

  if (providerId === 'google' || providerId === 'google-flash') {
    return id.startsWith('gemini-') && !id.includes('-tts') && !id.includes('embedding') && !id.includes('-image');
  }

  if (providerId === 'openai') {
    return (
      (id.startsWith('gpt-') || id.startsWith('o') || id.startsWith('chatgpt-')) &&
      !id.includes('transcribe') &&
      !id.includes('tts') &&
      !id.includes('embedding') &&
      !id.includes('image')
    );
  }

  if (providerId === 'anthropic') {
    return id.startsWith('claude-');
  }

  if (providerId === 'xai') {
    return id.startsWith('grok-') && !id.includes('image');
  }

  if (providerId === 'groq') {
    return !id.includes('whisper') && !id.includes('tts') && !id.includes('playai');
  }

  if (providerId === 'openrouter') {
    return (
      !id.includes(':batch') &&
      !id.includes('embedding') &&
      !id.includes('moderation') &&
      !id.includes('whisper') &&
      !id.includes('tts') &&
      !id.includes('image') &&
      !id.includes('audio')
    );
  }

  if (providerId === 'deepseek') {
    return id.startsWith('deepseek-') && !id.includes('embedding');
  }

  if (providerId === 'mistral') {
    return (
      !id.includes('embed') &&
      !id.includes('moderation') &&
      !id.includes('ocr') &&
      !id.includes('audio') &&
      !id.includes('tts')
    );
  }

  if (providerId === 'vercel') {
    return !id.includes('embedding') && !id.includes('image') && !id.includes('audio') && !id.includes(':batch');
  }

  if (providerId === 'lmstudio') {
    return !id.includes('embed') && !id.includes('image') && !id.includes('audio');
  }

  return true;
};

const normalizeTimestamp = (value) => {
  if (!value) return null;
  if (typeof value === 'number') return value;
  const parsed = Date.parse(value);
  return Number.isFinite(parsed) ? parsed : null;
};

const prioritize = (providerId, models = []) => {
  const priorityList = PROVIDER_PRIORITY[providerId] || [];
  const scored = models.map((model) => {
    const id = `${model.id || ''}`;
    const lower = id.toLowerCase();
    const priorityIndex = priorityList.findIndex((candidate) => lower.includes(candidate.toLowerCase()));
    return {
      ...model,
      __priority: priorityIndex === -1 ? Number.MAX_SAFE_INTEGER : priorityIndex,
      __created: normalizeTimestamp(model.created) || 0,
    };
  });

  scored.sort((a, b) => {
    if (a.__priority !== b.__priority) return a.__priority - b.__priority;
    if (a.__created !== b.__created) return b.__created - a.__created;
    return `${a.id}`.localeCompare(`${b.id}`);
  });

  return scored.map(({ __priority, __created, ...model }) => model);
};

const pickRecommendedModel = (providerId, models = []) => {
  const prioritized = prioritize(providerId, models);
  return prioritized[0]?.id || PROVIDER_FALLBACK_MODELS[providerId] || '';
};

const fetchJson = async (url, options = {}) => {
  const response = await fetch(url, options);
  if (!response.ok) {
    const text = await response.text();
    throw new Error(text || `${response.status} ${response.statusText}`);
  }

  return response.json();
};

const normalizeOpenAIStyleModels = (providerId, payload = {}) => {
  const items = Array.isArray(payload.data) ? payload.data : [];
  return prioritize(
    providerId,
    items
      .map((model) => ({
        id: model.id,
        label: model.name || model.id,
        ownedBy: model.owned_by,
        created: typeof model.created === 'number' ? model.created * 1000 : null,
        contextWindow: model.context_length || model.context_window || null,
      }))
      .filter((model) => isTextModelCandidate(providerId, model.id))
  );
};

const normalizeGeminiModels = (payload = {}, providerId = 'google') => {
  const models = Array.isArray(payload.models) ? payload.models : [];

  return prioritize(
    providerId,
    models
      .map((model) => {
        const id = `${model.name || ''}`.replace(/^models\//, '');
        return {
          id,
          label: model.displayName || id,
          description: model.description || '',
          supportedGenerationMethods: model.supportedGenerationMethods || [],
          inputTokenLimit: model.inputTokenLimit || null,
          outputTokenLimit: model.outputTokenLimit || null,
        };
      })
      .filter((model) => {
        const methods = model.supportedGenerationMethods || [];
        const canGenerate = methods.includes('generateContent') || methods.includes('streamGenerateContent');
        return canGenerate && isTextModelCandidate(providerId, model.id);
      })
  );
};

const normalizeAnthropicModels = (payload = {}) => {
  const items = Array.isArray(payload.data) ? payload.data : [];
  return prioritize(
    'anthropic',
    items
      .map((model) => ({
        id: model.id,
        label: model.display_name || model.id,
        created: normalizeTimestamp(model.created_at),
      }))
      .filter((model) => isTextModelCandidate('anthropic', model.id))
  );
};

const buildCatalog = (providerId, models = [], source = 'official-api') => ({
  success: true,
  providerId,
  providerName: PROVIDER_LABELS[providerId] || providerId,
  docsUrl: PROVIDER_DOCS[providerId] || '',
  models,
  recommendedModel: pickRecommendedModel(providerId, models),
  fetchedAt: Date.now(),
  source,
});

const requireApiKeyResult = (providerId, message) => ({
  success: false,
  providerId,
  providerName: PROVIDER_LABELS[providerId],
  docsUrl: PROVIDER_DOCS[providerId],
  requiresApiKey: true,
  models: [],
  recommendedModel: PROVIDER_FALLBACK_MODELS[providerId],
  error: message || `API key required to fetch ${PROVIDER_LABELS[providerId]} models.`,
});

const fetchProviderModelCatalog = async (providerId, { apiKey } = {}) => {
  if (!PROVIDER_LABELS[providerId]) {
    throw new Error(`Unsupported provider: ${providerId}`);
  }

  if (providerId === 'google' || providerId === 'google-flash') {
    if (!apiKey) return requireApiKeyResult(providerId, 'API key required to fetch Gemini models.');

    const payload = await fetchJson(`https://generativelanguage.googleapis.com/v1beta/models?key=${encodeURIComponent(apiKey)}`);
    return buildCatalog(providerId, normalizeGeminiModels(payload, providerId));
  }

  if (providerId === 'openai') {
    if (!apiKey) return requireApiKeyResult(providerId, 'API key required to fetch OpenAI models.');

    const payload = await fetchJson('https://api.openai.com/v1/models', {
      headers: { Authorization: `Bearer ${apiKey}` },
    });
    return buildCatalog(providerId, normalizeOpenAIStyleModels(providerId, payload));
  }

  if (providerId === 'anthropic') {
    if (!apiKey) return requireApiKeyResult(providerId, 'API key required to fetch Anthropic models.');

    const payload = await fetchJson('https://api.anthropic.com/v1/models', {
      headers: {
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
      },
    });
    return buildCatalog(providerId, normalizeAnthropicModels(payload));
  }

  if (providerId === 'groq') {
    if (!apiKey) return requireApiKeyResult(providerId, 'API key required to fetch Groq models.');

    const payload = await fetchJson('https://api.groq.com/openai/v1/models', {
      headers: { Authorization: `Bearer ${apiKey}` },
    });
    return buildCatalog(providerId, normalizeOpenAIStyleModels(providerId, payload));
  }

  if (providerId === 'xai') {
    if (!apiKey) return requireApiKeyResult(providerId, 'API key required to fetch xAI models.');

    const payload = await fetchJson('https://api.x.ai/v1/models', {
      headers: { Authorization: `Bearer ${apiKey}` },
    });
    return buildCatalog(providerId, normalizeOpenAIStyleModels(providerId, payload));
  }

  if (providerId === 'openrouter') {
    // OpenRouter's model catalog is public; a key is optional and only
    // improves rate limits.
    const headers = apiKey ? { Authorization: `Bearer ${apiKey}` } : {};
    const payload = await fetchJson('https://openrouter.ai/api/v1/models', { headers });
    return buildCatalog(providerId, normalizeOpenAIStyleModels(providerId, payload));
  }

  if (providerId === 'deepseek') {
    if (!apiKey) return requireApiKeyResult(providerId, 'API key required to fetch DeepSeek models.');

    const payload = await fetchJson('https://api.deepseek.com/models', {
      headers: { Authorization: `Bearer ${apiKey}` },
    });
    return buildCatalog(providerId, normalizeOpenAIStyleModels(providerId, payload));
  }

  if (providerId === 'mistral') {
    if (!apiKey) return requireApiKeyResult(providerId, 'API key required to fetch Mistral models.');

    const payload = await fetchJson('https://api.mistral.ai/v1/models', {
      headers: { Authorization: `Bearer ${apiKey}` },
    });
    return buildCatalog(providerId, normalizeOpenAIStyleModels(providerId, payload));
  }

  if (providerId === 'vercel') {
    if (!apiKey) return requireApiKeyResult(providerId, 'API key required to fetch Vercel AI Gateway models.');

    const payload = await fetchJson('https://ai-gateway.vercel.sh/v1/models', {
      headers: { Authorization: `Bearer ${apiKey}` },
    });
    return buildCatalog(providerId, normalizeOpenAIStyleModels(providerId, payload));
  }

  if (providerId === 'lmstudio') {
    // LM Studio's local OpenAI-compatible server needs no API key.
    const payload = await fetchJson('http://127.0.0.1:1234/v1/models');
    return buildCatalog(providerId, normalizeOpenAIStyleModels(providerId, payload), 'local-server');
  }

  return {
    success: false,
    providerId,
    providerName: PROVIDER_LABELS[providerId],
    docsUrl: PROVIDER_DOCS[providerId],
    models: [],
    recommendedModel: PROVIDER_FALLBACK_MODELS[providerId],
    error: `No discovery handler implemented for ${providerId}.`,
  };
};

module.exports = {
  CATALOG_TTL_MS,
  PROVIDER_API_KEY_STORE_KEYS,
  PROVIDER_DOCS,
  PROVIDER_FALLBACK_MODELS,
  PROVIDER_LABELS,
  PROVIDER_MODEL_STORE_KEYS,
  PROVIDER_PRIORITY,
  fetchProviderModelCatalog,
  getProviderApiKeyStoreKey: (providerId) => PROVIDER_API_KEY_STORE_KEYS[providerId],
  getProviderDocsUrl: (providerId) => PROVIDER_DOCS[providerId] || '',
  getProviderFallbackModel: (providerId) => PROVIDER_FALLBACK_MODELS[providerId] || '',
  getProviderLabel: (providerId) => PROVIDER_LABELS[providerId] || providerId,
  getProviderModelStoreKey: (providerId) => PROVIDER_MODEL_STORE_KEYS[providerId],
  pickRecommendedModel,
  prioritize,
};
