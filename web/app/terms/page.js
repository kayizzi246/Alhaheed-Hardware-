/**
 * The terms of service, for the Google Play listing and the app.
 *
 * Public: it opens without signing in. Plain words, and only the rules
 * the app and the shop really follow. If a rule changes in the plugin
 * (days to return goods, how credit works), change it here too.
 */
export const metadata = {
  title: 'Terms of service - Al Hadeed Hardware',
  description: 'The rules for using the Al Hadeed Hardware app: orders, prices, payment, credit, delivery and returns.',
};

const Section = ({ title, children }) => (
  <section className="mt-4">
    <h2 className="text-[13.5px] font-bold text-ink">{title}</h2>
    <div className="mt-2 space-y-2 text-[13px] leading-relaxed text-ink-2">{children}</div>
  </section>
);

export default function Terms() {
  return (
    <main className="mx-auto max-w-2xl px-4 py-12 sm:py-16">
      <p className="text-[12.5px] font-semibold text-brand-dark">Al Hadeed Hardware, Kampala</p>
      <h1 className="mt-1 text-[19px] leading-tight text-ink">Terms of service</h1>
      <p className="mt-2 text-[12.5px] text-ink-muted">Last updated 16 December 2026</p>

      <Section title="About these terms">
        <p>
          These terms are for the Al Hadeed Hardware phone app. The app belongs to Al Hadeed Uganda
          Limited, a steel and hardware shop at Kisenyi Gwanda Shopping Mall, TA293, Kampala, Uganda.
          When you use the app or place an order, you agree to these terms.
        </p>
      </Section>

      <Section title="Your account">
        <ul className="list-disc space-y-1.5 pl-5">
          <li>You can look at products without an account. To order, you sign in with your phone number.</li>
          <li>Give your real name and a phone number that is yours.</li>
          <li>Keep your sign-in code and password to yourself. Tell us at once if someone else uses your account.</li>
          <li>The app is for adults. It is not made for children.</li>
        </ul>
      </Section>

      <Section title="Prices and stock">
        <ul className="list-disc space-y-1.5 pl-5">
          <li>Prices are in Uganda shillings (UGX). They can change, but an order keeps the price it was placed at.</li>
          <li>We try to show the right stock. If we do not have all of an order, we give what we have, and you do not pay for the rest.</li>
          <li>You can ask for a discount in the app. The manager decides.</li>
        </ul>
      </Section>

      <Section title="Orders and payment">
        <ul className="list-disc space-y-1.5 pl-5">
          <li>You pay our shop, not the app: with cash, Mobile Money, bank or card, as the shop tells you. The app does not take money from your phone.</li>
          <li>Goods are given out after our Accounts desk has received your payment, or has approved your order on credit.</li>
          <li>If you tell us in the app that you have paid, we check that the money came before we count it.</li>
          <li>We can refuse or cancel an order, for example when goods are finished. If you had already paid, we give the money back.</li>
        </ul>
      </Section>

      <Section title="Goods on credit">
        <ul className="list-disc space-y-1.5 pl-5">
          <li>Some customers may take goods from our shop now and pay later. This is for goods from our shop only. We do not lend cash.</li>
          <li>The shop sets how much you can take and how many days you have to pay. You see your limit in the app.</li>
          <li>If you pay late, we can stop new orders on credit until you have paid.</li>
          <li>The shop can change or stop your credit. You must still pay for the goods you took.</li>
        </ul>
      </Section>

      <Section title="Collecting and delivery">
        <ul className="list-disc space-y-1.5 pl-5">
          <li>You can collect your goods from the shop or ask us to deliver.</li>
          <li>If you send someone to collect, give us their right name and details. We give the goods to that person.</li>
          <li>Check the goods when you receive them, and tell us at once if something is wrong.</li>
        </ul>
      </Section>

      <Section title="Returns">
        <ul className="list-disc space-y-1.5 pl-5">
          <li>You can ask to return goods in the app within 7 days of your order.</li>
          <li>Bring the goods back to the shop. Our store checks them, then Accounts approves the return.</li>
          <li>When a return is approved, the amount comes off your credit. If you owe nothing, we keep it for your next order.</li>
          <li>These terms do not take away any rights the law of Uganda gives you.</li>
        </ul>
      </Section>

      <Section title="Using the app fairly">
        <p>
          Do not place false orders, send false payment details, use another person&apos;s account, or try to
          break or copy the app. If you do, we can stop your account.
        </p>
      </Section>

      <Section title="If something goes wrong">
        <p>
          We work to keep the app open and correct, but sometimes it can stop or show a mistake. If the
          app does not work, you can still order at the shop. We are responsible for our goods and for the
          money you pay us, as the law of Uganda says.
        </p>
      </Section>

      <Section title="Your information">
        <p>
          Our <a href="/privacy" className="font-semibold text-brand-dark underline">Privacy policy</a> says what we
          collect and why. You can <a href="/delete-account" className="font-semibold text-brand-dark underline">delete your account</a> at
          any time. If you still owe the shop, you must still pay.
        </p>
      </Section>

      <Section title="Changes and the law">
        <p>
          If we change these terms, we will update this page and the date at the top. The law of Uganda
          applies to these terms.
        </p>
      </Section>

      <Section title="Talk to us">
        <p>
          Phone: <a href="tel:+256740522750" className="font-semibold text-brand-dark underline">0740 522 750</a><br />
          Email: <a href="mailto:info@alhadeed-ug.com" className="font-semibold text-brand-dark underline">info@alhadeed-ug.com</a><br />
          Shop: Kisenyi Gwanda Shopping Mall, TA293, Kampala
        </p>
      </Section>
    </main>
  );
}
