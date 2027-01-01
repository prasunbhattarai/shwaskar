package controller

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"strconv"
	"strings"

	"github.com/prasunbhattarai/shwaskar/backend/internal/domain/shared"
	"github.com/prasunbhattarai/shwaskar/backend/internal/presentation/http/response"
)

const maxJSONBytes = 1 << 20

func decodeJSON(w http.ResponseWriter, r *http.Request, dst any) error {
	b, err := io.ReadAll(http.MaxBytesReader(w, r.Body, maxJSONBytes))
	if want := r.Header.Get(response.ChecksumHeader); err == nil && want != "" {
		if sum := sha256.Sum256(b); !strings.EqualFold(want, hex.EncodeToString(sum[:])) {
			return shared.NewInvalid("CHECKSUM_MISMATCH", "The message was damaged on the way. Please retry.")
		}
	}
	if err == nil {
		err = json.NewDecoder(bytes.NewReader(b)).Decode(dst)
	}
	if err != nil {
		var tooLarge *http.MaxBytesError
		switch {
		case errors.As(err, &tooLarge):
			return shared.NewInvalid("PAYLOAD_TOO_LARGE", "The request body is too large.")
		case errors.Is(err, io.EOF):
			return shared.NewInvalid("INVALID_JSON", "The request body is empty.")
		default:
			return shared.NewInvalid("INVALID_JSON", "The request body is not valid JSON: "+err.Error())
		}
	}
	return nil
}

func queryInt(r *http.Request, key string, def int) int {
	if v, err := strconv.Atoi(r.URL.Query().Get(key)); err == nil {
		return v
	}
	return def
}
