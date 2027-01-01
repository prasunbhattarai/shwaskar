package shared

import (
	"errors"
	"fmt"
)

type ErrorKind int

const (
	KindInvalid ErrorKind = iota + 1
	KindUnauthorized
	KindForbidden
	KindNotFound
	KindConflict
	KindTooManyRequests
)

type FieldIssue struct {
	Field string
	Issue string
}

type Error struct {
	Kind              ErrorKind
	Code              string
	Message           string
	Details           []FieldIssue
	RetryAfterMinutes int
}

func (e *Error) Error() string { return fmt.Sprintf("%s: %s", e.Code, e.Message) }

func AsError(err error) (*Error, bool) {
	var de *Error
	ok := errors.As(err, &de)
	return de, ok
}

func NewInvalid(code, message string, details ...FieldIssue) *Error {
	return &Error{Kind: KindInvalid, Code: code, Message: message, Details: details}
}

func NewNotFound(entity string) *Error {
	return &Error{Kind: KindNotFound, Code: "NOT_FOUND", Message: entity + " not found"}
}

func NewForbidden(code, message string) *Error {
	return &Error{Kind: KindForbidden, Code: code, Message: message}
}

func NewConflict(code, message string) *Error {
	return &Error{Kind: KindConflict, Code: code, Message: message}
}

func NewUnauthorized(code, message string) *Error {
	return &Error{Kind: KindUnauthorized, Code: code, Message: message}
}

var ErrNotFound = errors.New("not found")

var ErrTokenReused = errors.New("refresh token reused")

var ErrDuplicate = errors.New("duplicate")

type Validator struct{ issues []FieldIssue }

func (v *Validator) Check(ok bool, field, issue string) {
	if !ok {
		v.issues = append(v.issues, FieldIssue{Field: field, Issue: issue})
	}
}

func (v *Validator) Err() error {
	if len(v.issues) == 0 {
		return nil
	}
	return NewInvalid("VALIDATION_FAILED", "One or more fields are invalid.", v.issues...)
}
