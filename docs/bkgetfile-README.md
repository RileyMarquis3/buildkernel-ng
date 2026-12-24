
What Was Fixed
<ul>
  <li> Credentials in wget: Added --user and --password via a Bash array (wget_auth) so passwords with special characters don't break the URL or word-split. </li>
  <li> ftp Heredoc & Exit Code: Removed quotes around <<-EOTEXT and "2>&1", indented with actual tabs so <<- strips them properly, and captured RETVAL=${PIPESTATUS[0]} so tee doesn't mask an FTP failure. </li>
  <li> lynx Fallback: Implemented your commented-out lynx -source block with -auth=ID:PASSWD support and redirected output to "$file". </li>
  <li> Modern Builtins: Replaced type -path with POSIX-standard command -v. </li>
  </ul>



Key curl Flags Used
<ul>
  <li> -f -s -S -L: Fails cleanly on HTTP errors (-f) instead of saving a 404 HTML page as your tarball, runs silently (-s) while still printing errors (-S), and follows redirects (-L). </li>
  <li> -z "$file": Mirrors wget --timestamping by only downloading the remote file if it is newer than the existing local copy (guarded by [[ -f "$file" ]] so curl doesn't complain when the file doesn't exist yet). </li>
  <li> -u "${user}:${password}": Passes credentials cleanly without embedding them in the URL string.</li>
</ul>
