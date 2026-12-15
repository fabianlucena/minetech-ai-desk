import { Tooltip } from '@mui/material';
import Icon from '@mui/icons-material/RestartAltTwoTone';

export default function RestartAuthenticationIcon(props) {
  return <Tooltip title={props.title || 'Reiniciar autenticación'}>
      <Icon {...props} />
    </Tooltip>;
}
