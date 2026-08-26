import type { DeepPartial, SiteConfig } from './config';

/**
 * Members-store build-time overrides. Operational settings (store name, email,
 * payment toggles, member access mode) live in Admin → Settings / D1.
 */
export const storeOverrides: DeepPartial<SiteConfig> = {
  currency: 'gbp',
  timeZone: 'Europe/London',
  features: { accounts: false },
  discounts: { enabled: false },
  tax: { enabled: false },
  payments: { provider: 'paypal' },
  shipping: {
    enabled: true,
    zones: [
      {
        name: 'United Kingdom',
        countries: ['GB'],
        rates: [
          { label: 'Collect at meeting', pricing: { type: 'pickup', amountCents: 0 } },
          { label: 'UK postage', amountCents: 395 },
        ],
        freeOverCents: null,
      },
    ],
  },
};
