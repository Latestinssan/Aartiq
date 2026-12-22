/**
 * Model Selector
 * 
 * Manages AI model selection and configuration.
 * Supports Ollama (local), Gemini, OpenAI, Anthropic, and more.
 */

const https = require('https');
const http = require('http');

class ModelSelector {
    constructor(storageManager) {
        this.storage = storageManager;
        this.preferences = null;
        this.ollamaStatus = null;
    }

    async initialize() {
        this.preferences = await this.storage.getModelPreferences();
        
        // Check Ollama status
        await this.checkOllama();
    }

    // Available models
    getAvailableProviders() {
        return [
            {
                id: 'ollama',
                name: 'Ollama (Local)',
                description: 'Run models locally on your machine',
                icon: '🖥️',
                requiresApiKey: false,
                models: [
                    { id: 'deepseek-r1:14b', name: 'DeepSeek R1 14B', memory: '16GB+', recommended: true },
                    { id: 'deepseek-r1:8b', name: 'DeepSeek R1 8B', memory: '8GB+', recommended: true },
                    { id: 'llama3:8b', name: 'Llama 3 8B', memory: '6GB+' },
                    { id: 'llama3:70b', name: 'Llama 3 70B', memory: '32GB+' },
                    { id: 'mistral:7b', name: 'Mistral 7B', memory: '4GB+' },
                    { id: 'mixtral:8x7b', name: 'Mixtral 8x7B', memory: '12GB+' },
                    { id: 'codellama:13b', name: 'CodeLlama 13B', memory: '8GB+' },
                    { id: 'phi3:14b', name: 'Phi-3 14B', memory: '8GB+' }
                ]
            },
            {
                id: 'gemini',
                name: 'Google Gemini',
                description: 'Free tier available, fast and capable',
                icon: '🔥',
                requiresApiKey: false,
                tier: 'Free',
                models: [
                    { id: 'gemini-4-carbon', name: 'Gemini 4 Carbon', recommended: true },
                    { id: 'gemini-4-neon', name: 'Gemini 4 Neon' },
                    { id: 'gemini-helium', name: 'Gemini Helium' },
                    { id: 'gemini-3.8-flash', name: 'Gemini 3.8 Flash', fast: true }
                ]
            },
            {
                id: 'openai',
                name: 'OpenAI',
                description: 'GPT-6 and reasoning models',
                icon: '☁️',
                requiresApiKey: true,
                models: [
                    { id: 'gpt-6.3-astra', name: 'GPT-6.3 Astra', recommended: true },
                    { id: 'gpt-6.2-astra', name: 'GPT-6.2 Astra' },
                    { id: 'gpt-6.2-sol', name: 'GPT-6.2 Sol', fast: true },
                    { id: 'gpt-6.1-terra', name: 'GPT-6.1 Terra' }
                ]
            },
            {
                id: 'anthropic',
                name: 'Anthropic Claude',
                description: 'Claude 5.6 family',
                icon: '🤖',
                requiresApiKey: true,
                models: [
                    { id: 'claude-sonnet-5.6', name: 'Claude Sonnet 5.6', recommended: true },
                    { id: 'claude-opus-5.6', name: 'Claude Opus 5.6' },
                    { id: 'claude-haiku-5.5', name: 'Claude Haiku 5.5', fast: true }
                ]
            },
            {
                id: 'groq',
                name: 'Groq',
                description: 'Fast inference, free tier available',
                icon: '⚡',
                requiresApiKey: false,
                tier: 'Free tier',
                models: [
                    { id: 'openai/gpt-oss-120b', name: 'GPT-OSS 120B', recommended: true },
                    { id: 'openai/gpt-oss-20b', name: 'GPT-OSS 20B', fast: true },
                    { id: 'moonshotai/kimi-k2', name: 'Kimi K2' },
                    { id: 'llama-3.3-70b-versatile', name: 'Llama 3.3 70B' }
                ]
            },
            {
                id: 'xai',
                name: 'xAI Grok',
                description: 'Grok 4 family',
                icon: '💫',
                requiresApiKey: true,
                models: [
                    { id: 'grok-4.7', name: 'Grok 4.7', recommended: true },
                    { id: 'grok-4.6', name: 'Grok 4.6' },
                    { id: 'grok-4-fast-reasoning', name: 'Grok 4 Fast Reasoning', fast: true }
                ]
            },
            {
                id: 'openrouter',
                name: 'OpenRouter',
                description: 'One key for hundreds of models',
                icon: '🧭',
                requiresApiKey: true,
                models: [
                    { id: 'openrouter/auto', name: 'Auto Router', recommended: true },
                    { id: 'anthropic/claude-sonnet-5.6', name: 'Claude Sonnet 5.6' },
                    { id: 'openai/gpt-6.3-astra', name: 'GPT-6.3 Astra' },
                    { id: 'google/gemini-4-carbon', name: 'Gemini 4 Carbon' },
                    { id: 'x-ai/grok-4.7', name: 'Grok 4.7' },
                    { id: 'deepseek/deepseek-v4.1-flash', name: 'DeepSeek V4.1 Flash', fast: true }
                ]
            },
            {
                id: 'deepseek',
                name: 'DeepSeek',
                description: 'Reasoning and coding models',
                icon: '🐋',
                requiresApiKey: true,
                models: [
                    { id: 'deepseek-v4-pro', name: 'DeepSeek V4 Pro', recommended: true },
                    { id: 'deepseek-v4.1-flash', name: 'DeepSeek V4.1 Flash', fast: true },
                    { id: 'deepseek-v3.2', name: 'DeepSeek V3.2' }
                ]
            },
            {
                id: 'mistral',
                name: 'Mistral AI',
                description: 'European frontier models',
                icon: '🌬️',
                requiresApiKey: true,
                models: [
                    { id: 'mistral-large-latest', name: 'Mistral Large', recommended: true },
                    { id: 'mistral-small-latest', name: 'Mistral Small', fast: true },
                    { id: 'codestral-latest', name: 'Codestral' }
                ]
            },
            {
                id: 'vercel',
                name: 'Vercel AI Gateway',
                description: 'Unified gateway to every major provider',
                icon: '▲',
                requiresApiKey: true,
                models: [
                    { id: 'openai/gpt-6.3-astra', name: 'GPT-6.3 Astra', recommended: true },
                    { id: 'anthropic/claude-sonnet-5.6', name: 'Claude Sonnet 5.6' },
                    { id: 'google/gemini-4-carbon', name: 'Gemini 4 Carbon' },
                    { id: 'xai/grok-4.7', name: 'Grok 4.7' }
                ]
            },
            {
                id: 'lmstudio',
                name: 'LM Studio (Local)',
                description: 'Run GGUF models locally with LM Studio',
                icon: '🖥️',
                requiresApiKey: false,
                models: [
                    { id: 'local-model', name: 'Loaded model (auto)', recommended: true }
                ]
            },
            {
                id: 'auto',
                name: 'Auto (Recommended)',
                description: 'Automatically selects best available model',
                icon: '🎯',
                requiresApiKey: false,
                models: [
                    { id: 'auto', name: 'Auto Select', recommended: true }
                ]
            }
        ];
    }

    async checkOllama() {
        const baseUrl = this.preferences.ollamaUrl || 'http://localhost:11434';
        
        try {
            const response = await this.httpGet(`${baseUrl}/api/tags`);
            const data = JSON.parse(response);
            
            this.ollamaStatus = {
                available: true,
                url: baseUrl,
                models: data.models?.map(m => m.name) || []
            };
            
            console.log(`[ModelSelector] Ollama available with ${this.ollamaStatus.models.length} models`);
            
        } catch (error) {
            this.ollamaStatus = {
                available: false,
                url: baseUrl,
                error: error.message
            };
            
            console.log('[ModelSelector] Ollama not available:', error.message);
        }
    }

    async pullModel(modelName) {
        if (!this.ollamaStatus?.available) {
            throw new Error('Ollama is not available');
        }

        const baseUrl = this.ollamaStatus.url;
        
        return new Promise((resolve, reject) => {
            const data = JSON.stringify({ name: modelName });
            
            const options = {
                hostname: new URL(baseUrl).hostname,
                port: new URL(baseUrl).port || 11434,
                path: '/api/pull',
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Content-Length': Buffer.byteLength(data)
                }
            };

            const req = http.request(options, (res) => {
                let body = '';
                res.on('data', chunk => body += chunk);
                res.on('end', () => {
                    try {
                        const result = JSON.parse(body);
                        if (result.status === 'success') {
                            resolve(result);
                        } else {
                            reject(new Error(body));
                        }
                    } catch {
                        resolve({ status: 'success' });
                    }
                });
            });

            req.on('error', reject);
            req.write(data);
            req.end();
        });
    }

    selectModel(taskType) {
        // Smart model selection based on task type
        const recommendations = {
            'ai-prompt': { provider: 'gemini', model: 'gemini-3.8-flash' },
            'web-scrape': { provider: 'gemini', model: 'gemini-3.8-flash' },
            'pdf-generate': { provider: 'ollama', model: '' },
            'shell': { provider: 'gemini', model: 'gemini-3.8-flash' },
            'workflow': { provider: 'gemini', model: 'gemini-3.8-flash' },
            'daily-brief': { provider: 'gemini', model: 'gemini-3.8-flash' }
        };

        // Check if Ollama is preferred and available
        if (this.preferences?.preferLocal && this.ollamaStatus?.available) {
            return { provider: 'ollama', model: '' };
        }

        return recommendations[taskType] || recommendations['ai-prompt'];
    }

    getModelInfo(provider, modelId) {
        const providers = this.getAvailableProviders();
        const p = providers.find(p => p.id === provider);
        if (!p) return null;
        
        const m = p.models.find(m => m.id === modelId);
        if (!m) return null;

        return {
            ...m,
            provider: p
        };
    }

    async setPreference(key, value) {
        this.preferences[key] = value;
        await this.storage.saveModelPreferences(this.preferences);
    }

    getPreferences() {
        return this.preferences;
    }

    // HTTP helper
    httpGet(url) {
        return new Promise((resolve, reject) => {
            const client = url.startsWith('https') ? https : http;
            
            client.get(url, (res) => {
                let data = '';
                res.on('data', chunk => data += chunk);
                res.on('end', () => resolve(data));
            }).on('error', reject);
        });
    }

    getStatus() {
        return {
            ollama: this.ollamaStatus,
            preferences: this.preferences,
            providers: this.getAvailableProviders()
        };
    }
}

module.exports = { ModelSelector };
