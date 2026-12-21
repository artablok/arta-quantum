package app

import (
	"strings"
	"testing"

	sdk "github.com/cosmos/cosmos-sdk/types"
	"github.com/stretchr/testify/require"
)

// TestBech32PrefixesRegression locks the Arta Quantum address prefixes.
// It fails if SetBech32Config is removed, altered or applied inconsistently.
func TestBech32PrefixesRegression(t *testing.T) {
	cfg := sdk.GetConfig()

	require.Equal(t, "arta", cfg.GetBech32AccountAddrPrefix())
	require.Equal(t, "artapub", cfg.GetBech32AccountPubPrefix())
	require.Equal(t, "artavaloper", cfg.GetBech32ValidatorAddrPrefix())
	require.Equal(t, "artavaloperpub", cfg.GetBech32ValidatorPubPrefix())
	require.Equal(t, "artavalcons", cfg.GetBech32ConsensusAddrPrefix())
	require.Equal(t, "artavalconspub", cfg.GetBech32ConsensusPubPrefix())
}

// TestAddressCodecPrefixesRoundTrip checks that the app's address codecs
// (not only the global config) encode and decode all three address kinds
// with the Arta Quantum prefixes.
func TestAddressCodecPrefixesRoundTrip(t *testing.T) {
	app := Setup(t, false)

	accBz := []byte("01234567890123456789") // 20 bytes
	valBz := []byte("98765432109876543210")
	consBz := []byte("11111111111111111111")

	accStr, err := app.AccountKeeper.AddressCodec().BytesToString(accBz)
	require.NoError(t, err)
	require.True(t, strings.HasPrefix(accStr, "arta1"), "account address: %s", accStr)
	accBack, err := app.AccountKeeper.AddressCodec().StringToBytes(accStr)
	require.NoError(t, err)
	require.Equal(t, accBz, accBack)

	valStr, err := app.StakingKeeper.ValidatorAddressCodec().BytesToString(valBz)
	require.NoError(t, err)
	require.True(t, strings.HasPrefix(valStr, "artavaloper1"), "validator address: %s", valStr)
	valBack, err := app.StakingKeeper.ValidatorAddressCodec().StringToBytes(valStr)
	require.NoError(t, err)
	require.Equal(t, valBz, valBack)

	consStr, err := app.StakingKeeper.ConsensusAddressCodec().BytesToString(consBz)
	require.NoError(t, err)
	require.True(t, strings.HasPrefix(consStr, "artavalcons1"), "consensus address: %s", consStr)
	consBack, err := app.StakingKeeper.ConsensusAddressCodec().StringToBytes(consStr)
	require.NoError(t, err)
	require.Equal(t, consBz, consBack)

	// Also through the staking keeper's own codecs (used for validator records).
	valStr2, err := app.StakingKeeper.ValidatorAddressCodec().BytesToString(valBz)
	require.NoError(t, err)
	require.Equal(t, valStr, valStr2)
}
