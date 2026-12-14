/*
 * Copyright © 2024 Twilio Inc.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *    http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

package com.twilio.passkeys.models

import kotlinx.serialization.Serializable

/**
 * Represents a request for authenticating a passkey.
 *
 * @property publicKey The public key associated with the authentication request.
 * @property preferImmediatelyAvailableCredentials When `true` (the default), authentication fails if no
 * passkey is available on the device, instead of offering the cross-device (QR code) sign-in. The error is
 * [com.twilio.passkeys.exception.TwilioException.NoCredentialException] on Android and
 * [com.twilio.passkeys.exception.TwilioException.UserCanceledException] on iOS. When `false`, the
 * cross-device sign-in is offered.
 */
@Serializable
data class AuthenticatePasskeyRequest(
  val publicKey: AuthenticatePasskeyRequestPublicKey,
  val preferImmediatelyAvailableCredentials: Boolean = true,
)

/**
 * Represents the public key information used for authenticating a passkey.
 *
 * @property challenge The challenge string used for authentication.
 * @property timeout The timeout for the authentication request.
 * @property rpId The relying party ID.
 * @property allowCredentials The list of allowed credentials for authentication.
 * @property userVerification The user verification method.
 */
@Serializable
data class AuthenticatePasskeyRequestPublicKey(
  var challenge: String,
  val timeout: Long,
  val rpId: String,
  val allowCredentials: List<KeyCredential>,
  val userVerification: String,
)
