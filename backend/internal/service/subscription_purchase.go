package service

import (
	"context"
	"math"
	"strings"

	infraerrors "github.com/Wei-Shaw/sub2api/internal/pkg/errors"
)

var (
	ErrPurchasePlanNotFound  = infraerrors.BadRequest("PURCHASE_PLAN_NOT_FOUND", "purchase plan not found")
	ErrPurchaseGroupNotFound = infraerrors.NotFound("PURCHASE_GROUP_NOT_FOUND", "matching purchase group not found")
)

type SelfServicePurchasePlan struct {
	Code         string
	DisplayName  string
	PriceCNY     float64
	ValidityDays int
	DailyLimit   *float64
	MonthlyLimit *float64
}

func purchaseFloatPointer(value float64) *float64 {
	v := value
	return &v
}

var selfServicePurchasePlans = []SelfServicePurchasePlan{
	{
		Code:         "DAY_90",
		DisplayName:  "2.9元codex90刀体验天卡",
		PriceCNY:     2.9,
		ValidityDays: 1,
		DailyLimit:   purchaseFloatPointer(90),
	},
	{
		Code:         "MONTH_90",
		DisplayName:  "40元codex90刀月卡",
		PriceCNY:     40,
		ValidityDays: 30,
		MonthlyLimit: purchaseFloatPointer(90),
	},
	{
		Code:         "MONTH_135",
		DisplayName:  "60元codex135刀月卡",
		PriceCNY:     60,
		ValidityDays: 30,
		MonthlyLimit: purchaseFloatPointer(135),
	},
	{
		Code:         "MONTH_200",
		DisplayName:  "80元codex200刀月卡",
		PriceCNY:     80,
		ValidityDays: 30,
		MonthlyLimit: purchaseFloatPointer(200),
	},
	{
		Code:         "MONTH_300",
		DisplayName:  "160元codex300刀月卡",
		PriceCNY:     160,
		ValidityDays: 30,
		MonthlyLimit: purchaseFloatPointer(300),
	},
}

func GetSelfServicePurchasePlan(code string) (*SelfServicePurchasePlan, error) {
	normalized := strings.ToUpper(strings.TrimSpace(code))
	for i := range selfServicePurchasePlans {
		plan := &selfServicePurchasePlans[i]
		if plan.Code == normalized {
			return plan, nil
		}
	}
	return nil, ErrPurchasePlanNotFound
}

func (s *SubscriptionService) ResolveSelfServicePurchaseGroup(ctx context.Context, code string) (*Group, *SelfServicePurchasePlan, error) {
	plan, err := GetSelfServicePurchasePlan(code)
	if err != nil {
		return nil, nil, err
	}

	groups, err := s.groupRepo.ListActiveByPlatform(ctx, PlatformOpenAI)
	if err != nil {
		return nil, nil, err
	}

	var matchedGroup *Group
	for i := range groups {
		group := &groups[i]
		if !group.IsSubscriptionType() {
			continue
		}

		matchesPlan := false
		if plan.DailyLimit != nil && group.HasDailyLimit() && !group.HasWeeklyLimit() && !group.HasMonthlyLimit() {
			matchesPlan = nearlyEqualFloat(*group.DailyLimitUSD, *plan.DailyLimit)
		}

		if plan.MonthlyLimit != nil && group.HasMonthlyLimit() && !group.HasDailyLimit() && !group.HasWeeklyLimit() {
			matchesPlan = nearlyEqualFloat(*group.MonthlyLimitUSD, *plan.MonthlyLimit)
		}

		if !matchesPlan {
			continue
		}

		if matchedGroup == nil || group.ID < matchedGroup.ID {
			matchedGroup = group
		}
	}

	if matchedGroup == nil {
		return nil, nil, ErrPurchaseGroupNotFound
	}

	return matchedGroup, plan, nil
}

func nearlyEqualFloat(a, b float64) bool {
	return math.Abs(a-b) < 0.000001
}
