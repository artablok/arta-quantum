package app

import (
	"bytes"
	"encoding/base64"
	"encoding/json"
	"testing"

	"github.com/cosmos/gogoproto/proto"
	"github.com/stretchr/testify/require"

	sdkmath "cosmossdk.io/math"
	codectypes "github.com/cosmos/cosmos-sdk/codec/types"
	secp256k1 "github.com/cosmos/cosmos-sdk/crypto/keys/secp256k1"
	sdk "github.com/cosmos/cosmos-sdk/types"
	txtypes "github.com/cosmos/cosmos-sdk/types/tx"
	signingtypes "github.com/cosmos/cosmos-sdk/types/tx/signing"
	banktypes "github.com/cosmos/cosmos-sdk/x/bank/types"
)

// TestSignDocFixture builds the canonical SIGN_MODE_DIRECT SignDoc for a
// synthetic transfer and verifies its structure end to end. Run with -v to
// print the fixture embedded in docs/wallet-integration.md:
//
//	go test ./app -run TestSignDocFixture -v
//
// chain_id and account_number are fields of SignDoc itself (NOT of AuthInfo);
// the account sequence lives in AuthInfo.signer_infos. The fixture uses
// freshly generated synthetic keys each run; the documented copy is stable in
// shape and marked synthetic.
func TestSignDocFixture(t *testing.T) {
	priv := secp256k1.GenPrivKey()
	from := sdk.AccAddress(priv.PubKey().Address().Bytes())
	require.Len(t, from, 20)
	require.NoError(t, sdk.VerifyAddressFormat(from))
	to := sdk.AccAddress(bytes.Repeat([]byte{0x42}, 20)) // exact 20-byte synthetic receiver
	require.Len(t, to, 20)
	require.NoError(t, sdk.VerifyAddressFormat(to))

	msg := banktypes.NewMsgSend(from, to, sdk.NewCoins(sdk.NewCoin(BaseDenom, sdkmath.NewInt(1_000_000))))
	msgAny, err := codectypes.NewAnyWithValue(msg)
	require.NoError(t, err)
	pubAny, err := codectypes.NewAnyWithValue(priv.PubKey())
	require.NoError(t, err)

	body := &txtypes.TxBody{
		Messages: []*codectypes.Any{msgAny},
		Memo:     "arta wallet sign fixture",
	}
	authInfo := &txtypes.AuthInfo{
		SignerInfos: []*txtypes.SignerInfo{
			{
				PublicKey: pubAny,
				ModeInfo: &txtypes.ModeInfo{
					Sum: &txtypes.ModeInfo_Single_{
						Single: &txtypes.ModeInfo_Single{Mode: signingtypes.SignMode_SIGN_MODE_DIRECT},
					},
				},
				Sequence: 0,
			},
		},
		Fee: &txtypes.Fee{
			Amount:   sdk.NewCoins(sdk.NewCoin(BaseDenom, sdkmath.NewInt(5_000))),
			GasLimit: 87_548,
		},
	}

	bodyBytes, err := proto.Marshal(body)
	require.NoError(t, err)
	authInfoBytes, err := proto.Marshal(authInfo)
	require.NoError(t, err)

	signDoc := &txtypes.SignDoc{
		BodyBytes:     bodyBytes,
		AuthInfoBytes: authInfoBytes,
		ChainId:       "arta-quantum-devnet-1",
		AccountNumber: 7,
	}
	signDocBytes, err := proto.Marshal(signDoc)
	require.NoError(t, err)

	// Structural verification: the SignDoc round-trips and its parts decode.
	var decoded txtypes.SignDoc
	require.NoError(t, proto.Unmarshal(signDocBytes, &decoded))
	require.Equal(t, signDoc.ChainId, decoded.ChainId)
	require.Equal(t, signDoc.AccountNumber, decoded.AccountNumber)
	require.Equal(t, bodyBytes, decoded.BodyBytes)
	require.Equal(t, authInfoBytes, decoded.AuthInfoBytes)

	var decodedBody txtypes.TxBody
	require.NoError(t, proto.Unmarshal(decoded.BodyBytes, &decodedBody))
	require.Equal(t, "arta wallet sign fixture", decodedBody.Memo)
	require.Len(t, decodedBody.Messages, 1)
	var decodedMsg banktypes.MsgSend
	require.NoError(t, proto.Unmarshal(decodedBody.Messages[0].Value, &decodedMsg))
	require.Equal(t, from.String(), decodedMsg.FromAddress)
	require.Equal(t, to.String(), decodedMsg.ToAddress)
	require.Equal(t, sdk.NewCoins(sdk.NewCoin(BaseDenom, sdkmath.NewInt(1_000_000))), decodedMsg.Amount)

	var decodedAuthInfo txtypes.AuthInfo
	require.NoError(t, proto.Unmarshal(decoded.AuthInfoBytes, &decodedAuthInfo))
	require.Len(t, decodedAuthInfo.SignerInfos, 1)
	require.Equal(t, signingtypes.SignMode_SIGN_MODE_DIRECT,
		decodedAuthInfo.SignerInfos[0].ModeInfo.GetSingle().Mode)
	require.Equal(t, uint64(0), decodedAuthInfo.SignerInfos[0].Sequence)
	require.Equal(t, uint64(87_548), decodedAuthInfo.Fee.GasLimit)

	fixture := map[string]any{
		"sign_mode":         "SIGN_MODE_DIRECT",
		"chain_id":          signDoc.ChainId,
		"account_number":    "7",
		"body_bytes":        base64.StdEncoding.EncodeToString(bodyBytes),
		"auth_info_bytes":   base64.StdEncoding.EncodeToString(authInfoBytes),
		"synthetic_from":    from.String(),
		"sign_doc_note":     "chain_id and account_number are SignDoc fields; sequence lives in AuthInfo.signer_infos",
		"synthetic_warning": "generated with disposable synthetic keys; never use on any live network",
	}
	out, err := json.MarshalIndent(fixture, "", "  ")
	require.NoError(t, err)
	t.Logf("SignDoc fixture:\n%s", string(out))
}
