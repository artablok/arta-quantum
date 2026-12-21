package app

import (
	"strings"
	"testing"

	"github.com/stretchr/testify/require"

	sdk "github.com/cosmos/cosmos-sdk/types"
	authtypes "github.com/cosmos/cosmos-sdk/x/auth/types"
	govtypes "github.com/cosmos/cosmos-sdk/x/gov/types"
)

// TestGovModuleAuthorityRoundTrip pins the only privileged authority of the
// chain: the gov module account. It verifies that the authority string used
// by keepers round-trips through the account codec, uses the "arta" prefix,
// and resolves to the "gov" module account — guarding against silent
// authority changes or accidental use of a plain account.
func TestGovModuleAuthorityRoundTrip(t *testing.T) {
	app := Setup(t, false)
	ctx := app.NewContext(false)

	// 1. Authority is the deterministic gov module address.
	govAccAddr := authtypes.NewModuleAddress(govtypes.ModuleName)

	// 2. Every keeper that takes an authority agrees on its string form.
	authority, err := app.AccountKeeper.AddressCodec().BytesToString(govAccAddr)
	require.NoError(t, err)
	require.True(t, strings.HasPrefix(authority, "arta1"), "gov authority: %s", authority)

	bankAuthority := app.BankKeeper.GetAuthority()
	require.Equal(t, authority, bankAuthority, "bank authority mismatch")

	stakingAuthority := app.StakingKeeper.GetAuthority()
	require.Equal(t, authority, stakingAuthority, "staking authority mismatch")

	govAuthority := app.GovKeeper.GetAuthority()
	require.Equal(t, authority, govAuthority, "gov keeper authority mismatch")

	// 3. The authority string decodes back to the same bytes (round-trip).
	roundTripped, err := app.AccountKeeper.AddressCodec().StringToBytes(authority)
	require.NoError(t, err)
	require.Equal(t, sdk.AccAddress(govAccAddr), sdk.AccAddress(roundTripped))

	// 4. It is a module account named "gov" — not a user key.
	govAccount := app.AccountKeeper.GetModuleAccount(ctx, govtypes.ModuleName)
	require.NotNil(t, govAccount)
	encoded, err := app.AccountKeeper.AddressCodec().BytesToString(govAccount.GetAddress())
	require.NoError(t, err)
	require.Equal(t, authority, encoded)
}
