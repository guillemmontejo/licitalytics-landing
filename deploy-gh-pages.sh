#!/usr/bin/env bash
# Deploy Licitalytics landing page to GitHub Pages
# Requires: GH_TOKEN env var with write access to guillemmontejo/licitalytics-landing
set -euo pipefail

REPO_OWNER="guillemmontejo"
REPO_NAME="licitalytics-landing"
BRANCH="gh-pages"
CNAME="licitalytics.laketab.com"
DOMAIN_OPTION="${1:-laketab}"  # Pass "custom" as arg to use licitalytics.com

echo "==> Configuring git..."
git config --global user.email "cto@laketab.com"
git config --global user.name "LakeTab CTO (Paperclip)"

echo "==> Checking for repo: $REPO_OWNER/$REPO_NAME..."
REPO_CHECK=$(curl -s -o /dev/null -w "%{http_code}" \
  -H "Authorization: Bearer $GH_TOKEN" \
  "https://api.github.com/repos/$REPO_OWNER/$REPO_NAME")

if [ "$REPO_CHECK" = "404" ]; then
  echo "==> Creating GitHub repository..."
  curl -s -X POST \
    -H "Authorization: Bearer $GH_TOKEN" \
    -H "Content-Type: application/json" \
    "https://api.github.com/user/repos" \
    -d "{
      \"name\": \"$REPO_NAME\",
      \"description\": \"Licitalytics landing page with email waitlist\",
      \"homepage\": \"https://$CNAME\",
      \"private\": false,
      \"has_issues\": false,
      \"has_projects\": false,
      \"has_wiki\": false,
      \"auto_init\": false
    }" | python3 -c "import sys,json; d=json.load(sys.stdin); print('Created:', d.get('html_url', d.get('message', 'unknown')))"
else
  echo "==> Repository already exists."
fi

echo "==> Initializing git in current directory..."
TMPDIR=$(mktemp -d)
cp -r . "$TMPDIR/site"
cd "$TMPDIR/site"

git init
git checkout -b "$BRANCH"
git add .

# Add CNAME for custom domain
if [ "$DOMAIN_OPTION" = "laketab" ]; then
  echo "$CNAME" > CNAME
else
  echo "licitalytics.com" > CNAME
fi

git add CNAME
git commit -m "Deploy Licitalytics landing page

Co-Authored-By: Paperclip <noreply@paperclip.ing>"

echo "==> Pushing to GitHub..."
git remote add origin "https://$GH_TOKEN@github.com/$REPO_OWNER/$REPO_NAME.git"
git push -f origin "$BRANCH"

echo "==> Enabling GitHub Pages..."
curl -s -X POST \
  -H "Authorization: Bearer $GH_TOKEN" \
  -H "Content-Type: application/json" \
  "https://api.github.com/repos/$REPO_OWNER/$REPO_NAME/pages" \
  -d "{
    \"source\": { \"branch\": \"$BRANCH\", \"path\": \"/\" }
  }" | python3 -c "import sys,json; d=json.load(sys.stdin); print('Pages URL:', d.get('html_url', d.get('message', 'check GitHub')))"

echo ""
echo "==> Done! The site will be live at:"
echo "    https://$REPO_OWNER.github.io/$REPO_NAME"
echo "    (or https://$CNAME once DNS is configured)"
echo ""
echo "DNS setup required for custom domain:"
echo "    Add CNAME record: $CNAME -> $REPO_OWNER.github.io"
