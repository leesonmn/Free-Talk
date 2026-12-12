#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/voice-check
fixtures="$PWD/.build/voice-check"
say -v Tingting -r 170 -o "$fixtures/speech.aiff" '你好，今天天气很好，小米遥控器已经连接成功。'
afconvert -f WAVE -d LEI16@16000 -c 1 "$fixtures/speech.aiff" "$fixtures/speech.wav"
export SAYALL_TEST_WAV="$fixtures/speech.wav"
export SAYALL_TEST_SCREEN="$fixtures/VoiceTest.png"
bash ./compile.sh test --filter 'LocalStickerLayoutTests|MCPClientIntegrationServiceTests|SayAllMCPIntegrationConfigTests|SayAllMCPAuthorizationStoreTests|SayAllMCPHistoryStoreTests|SayAllMCPAuditLogTests|LocalATVVRecognitionTests|LocalSpeechRouteTests|ATVVProtocolTests|BluetoothVoiceStopPolicyTests|VoiceKeyModeTests|OnboardingVoicePairingPlanTests|BluetoothLifecycleTests|RemoteVoiceFunctionMapperTests|VoiceMappingHealthPolicyTests|VoiceFunctionKeyLatchTests|ATVVCommandTransmissionTests|VoiceInputCapabilityMatrixTests|CoreVoiceInputJourneyTests'
