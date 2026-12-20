import { Section } from "../../components/ui.jsx";
import MyPhotoPanel from "../../components/MyPhotoPanel.jsx";

export default function CustomerProfile({ session }) {
  const user = session?.user || {};
  return (
    <Section title="My profile" sub="Your photo shows in the top bar and in your chats with workshops.">
      <dl className="facts profile-facts">
        <div>
          <dt>Name</dt>
          <dd>{user.name || "-"}</dd>
        </div>
        <div>
          <dt>Email</dt>
          <dd>{user.email || "-"}</dd>
        </div>
      </dl>
      <h3 className="sub-title">Profile photo</h3>
      <MyPhotoPanel name={user.name || user.email} label="Profile photo" />
    </Section>
  );
}
