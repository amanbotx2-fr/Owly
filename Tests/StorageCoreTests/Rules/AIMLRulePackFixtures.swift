@testable import StorageCore

enum AIMLRulePackFixtures {
    struct ApplicationFixture {
        let application: String
        let path: String
        let ruleID: String
        let recommendation: IntelligenceRecommendation.Kind
    }

    struct ClassificationFixture {
        let path: String
        let ruleID: String
        let riskLevel: RiskLevel
        let safeToDelete: Bool
        let recommendation: IntelligenceRecommendation.Kind
    }

    struct PrecedenceFixture {
        let path: String
        let winningRuleID: String
        let discardedRuleID: String
    }

    static let applicationFixtures = [
        ApplicationFixture(
            application: "Ollama",
            path: "~/.ollama/logs/server.log",
            ruleID: "ollama-logs",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "LM Studio",
            path: "~/.lmstudio/models/publisher/model/model.gguf",
            ruleID: "lm-studio-models",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "ComfyUI",
            path:
                "~/Library/Application Support/ComfyUI/extra_models_config.yaml",
            ruleID: "comfyui-desktop-configuration",
            recommendation: .keep
        ),
        ApplicationFixture(
            application: "Stable Diffusion WebUI (AUTOMATIC1111)",
            path:
                "~/stable-diffusion-webui/models/Stable-diffusion/model.safetensors",
            ruleID: "a1111-checkpoints",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "InvokeAI",
            path: "~/invokeai/models/core/model.safetensors",
            ruleID: "invokeai-models",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Hugging Face Hub",
            path: "~/.cache/huggingface/xet/chunk_cache/chunk",
            ruleID: "hugging-face-xet-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Transformers",
            path: "~/.cache/huggingface/transformers/model.bin",
            ruleID: "transformers-legacy-cache",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "PyTorch Hub",
            path: "~/.cache/torch/hub/checkpoints/resnet50.pth",
            ruleID: "pytorch-hub-cache",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "TensorFlow Hub",
            path: "~/.cache/tfhub_modules/module/saved_model.pb",
            ruleID: "tensorflow-hub-cache",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Whisper",
            path: "~/.cache/whisper/large-v3.pt",
            ruleID: "whisper-model-cache",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Open WebUI",
            path: "~/.open-webui/webui.db",
            ruleID: "open-webui-data",
            recommendation: .keep
        ),
    ]

    static let classificationFixtures = [
        ClassificationFixture(
            path: "~/Library/Caches/ollama/cache.db",
            ruleID: "ollama-cache",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/.cache/huggingface/xet/shard_cache/shard",
            ruleID: "hugging-face-xet-cache",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/invokeai/models/.download_cache/model.tmp",
            ruleID: "invokeai-download-cache",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/.ollama/models/blobs/sha256-model",
            ruleID: "ollama-models",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path: "~/stable-diffusion-webui/models/Lora/style.safetensors",
            ruleID: "a1111-loras",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path: "~/.cache/whisper/turbo.pt",
            ruleID: "whisper-model-cache",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path: "~/.ollama/id_ed25519",
            ruleID: "ollama-configuration",
            riskLevel: .critical,
            safeToDelete: false,
            recommendation: .keep
        ),
        ClassificationFixture(
            path: "~/.cache/huggingface/token",
            ruleID: "hugging-face-authentication",
            riskLevel: .critical,
            safeToDelete: false,
            recommendation: .keep
        ),
        ClassificationFixture(
            path: "~/.open-webui/webui.db",
            ruleID: "open-webui-data",
            riskLevel: .critical,
            safeToDelete: false,
            recommendation: .keep
        ),
    ]

    static let precedenceFixtures = [
        PrecedenceFixture(
            path: "~/.ollama/logs/server.log",
            winningRuleID: "ollama-logs",
            discardedRuleID: "ollama-configuration"
        ),
        PrecedenceFixture(
            path: "~/.ollama/models/blobs/sha256-model",
            winningRuleID: "ollama-models",
            discardedRuleID: "ollama-configuration"
        ),
        PrecedenceFixture(
            path: "~/.lmstudio/models/publisher/model/model.gguf",
            winningRuleID: "lm-studio-models",
            discardedRuleID: "lm-studio-configuration"
        ),
        PrecedenceFixture(
            path: "~/invokeai/models/.download_cache/model.tmp",
            winningRuleID: "invokeai-download-cache",
            discardedRuleID: "invokeai-models"
        ),
    ]

    static let protectedPaths = [
        "~/.ollama/id_ed25519",
        "~/Library/Application Support/Ollama/config.json",
        "~/.lmstudio/config-presets/default.json",
        "~/Library/Application Support/ComfyUI/extra_models_config.yaml",
        "~/stable-diffusion-webui/config.json",
        "~/stable-diffusion-webui/extensions/controlnet/config.json",
        "~/invokeai/invokeai.yaml",
        "~/invokeai/databases/invokeai.db",
        "~/.cache/huggingface/token",
        "~/.open-webui/webui.db",
    ]

    static let reviewedModelPaths = [
        "~/.ollama/models/blobs/sha256-model",
        "~/.lmstudio/models/publisher/model/model.gguf",
        "~/stable-diffusion-webui/models/Stable-diffusion/model.safetensors",
        "~/stable-diffusion-webui/models/Lora/style.safetensors",
        "~/stable-diffusion-webui/embeddings/concept.pt",
        "~/invokeai/models/core/model.safetensors",
        "~/.cache/huggingface/transformers/model.bin",
        "~/.cache/torch/hub/checkpoints/resnet50.pth",
        "~/.cache/tfhub_modules/module/saved_model.pb",
        "~/.cache/whisper/large-v3.pt",
    ]

    static let unknownPaths = [
        "~/Notebooks/research.ipynb",
        "~/Datasets/images/train/cat.png",
        "~/Experiments/run-42/checkpoint.safetensors",
        "~/Projects/PythonAI/.venv/bin/python",
        "~/Projects/ComfyUI/models/checkpoints/custom.safetensors",
        "~/AI/ComfyUI/models/loras/custom.safetensors",
        "~/Projects/stable-diffusion-webui/models/Stable-diffusion/model.safetensors",
        "~/Projects/InvokeAI/models/private.safetensors",
        "~/invokeai/autoimport/lora/legacy.safetensors",
        "~/invokeai/outputs/unique-artwork.png",
        "~/.cache/huggingface/hub/datasets--owner--corpus/blobs/data",
        "~/.cache/huggingface/hub/models--owner--model/blobs/weights",
        "~/Research/custom-models/model.gguf",
    ]
}
